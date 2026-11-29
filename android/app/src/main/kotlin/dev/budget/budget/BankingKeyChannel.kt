package dev.budget.budget

import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyPermanentlyInvalidatedException
import android.security.keystore.KeyProtection
import android.security.keystore.KeyProperties
import android.security.keystore.UserNotAuthenticatedException
import androidx.biometric.BiometricManager.Authenticators.BIOMETRIC_STRONG
import androidx.biometric.BiometricManager.Authenticators.DEVICE_CREDENTIAL
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import androidx.fragment.app.FragmentActivity
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayInputStream
import java.security.KeyFactory
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.PrivateKey
import java.security.Signature
import java.security.cert.CertificateFactory
import java.security.spec.PKCS8EncodedKeySpec
import java.util.Base64
import java.util.Calendar
import javax.security.auth.x500.X500Principal

/**
 * Enable Banking signing key in the Android Keystore (ADR 0004).
 * RSA 2048, SHA-256 / PKCS#1 v1.5, usable only after the user authenticated
 * (fingerprint or device credential, valid 30 s). No method exports the private key.
 */
class BankingKeyChannel(private val activity: FragmentActivity) {
    private companion object {
        const val CHANNEL = "dev.budget/banking_key"
        const val ALIAS = "enable_banking_signing_key"
        const val PROVIDER = "AndroidKeyStore"
        const val AUTH_SECONDS = 30
    }

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler(::onCall)
    }

    private fun keyStore(): KeyStore = KeyStore.getInstance(PROVIDER).apply { load(null) }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "exists" -> result.success(exists())
                "generate" -> {
                    generate()
                    result.success(null)
                }
                "importKey" -> {
                    val pkcs8 = call.argument<ByteArray>("pkcs8")
                        ?: throw IllegalArgumentException("pkcs8")
                    val certificate = call.argument<String>("certificate")
                        ?: throw IllegalArgumentException("certificate")
                    importKey(pkcs8, certificate)
                    result.success(null)
                }
                "certificatePem" -> result.success(certificatePem())
                "sign" -> {
                    val data = call.arguments as ByteArray
                    authenticate(
                        onSuccess = {
                            try {
                                result.success(sign(data))
                            } catch (e: Exception) {
                                fail(result, e)
                            }
                        },
                        onDenied = { result.error("auth_denied", it, null) },
                    )
                }
                "delete" -> {
                    keyStore().deleteEntry(ALIAS)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            fail(result, e)
        }
    }

    private fun fail(result: MethodChannel.Result, e: Exception) {
        if (e is KeyPermanentlyInvalidatedException) {
            result.error("key_invalidated", e.message, null)
        } else {
            result.error("keystore_error", e.message, null)
        }
    }

    /** True when the key is there; throws KeyPermanentlyInvalidatedException when dropped. */
    private fun exists(): Boolean {
        val ks = keyStore()
        if (!ks.containsAlias(ALIAS)) return false
        val key = ks.getKey(ALIAS, null) as? PrivateKey ?: return false
        try {
            Signature.getInstance("SHA256withRSA").initSign(key)
        } catch (e: UserNotAuthenticatedException) {
            // The key is fine: it only waits for the user to authenticate.
        }
        return true
    }

    private fun generate() {
        val start = Calendar.getInstance()
        val end = Calendar.getInstance().apply { add(Calendar.YEAR, 10) }
        val spec = KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_SIGN)
            .setKeySize(2048)
            .setDigests(KeyProperties.DIGEST_SHA256)
            .setSignaturePaddings(KeyProperties.SIGNATURE_PADDING_RSA_PKCS1)
            .setUserAuthenticationRequired(true)
            .setUserAuthenticationParameters(
                AUTH_SECONDS,
                KeyProperties.AUTH_BIOMETRIC_STRONG or KeyProperties.AUTH_DEVICE_CREDENTIAL,
            )
            .setCertificateSubject(X500Principal("CN=budget"))
            .setCertificateNotBefore(start.time)
            .setCertificateNotAfter(end.time)
            .build()
        keyStore().deleteEntry(ALIAS)
        KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_RSA, PROVIDER).run {
            initialize(spec)
            generateKeyPair()
        }
    }

    /**
     * Puts a key made by the app (PKCS#8 DER) in the Keystore with the same
     * protection as a generated one. After this the key cannot leave the Keystore.
     */
    private fun importKey(pkcs8: ByteArray, certificatePem: String) {
        try {
            val key = KeyFactory.getInstance(KeyProperties.KEY_ALGORITHM_RSA)
                .generatePrivate(PKCS8EncodedKeySpec(pkcs8))
            val certificate = CertificateFactory.getInstance("X.509")
                .generateCertificate(ByteArrayInputStream(certificatePem.toByteArray()))
            val protection = KeyProtection.Builder(KeyProperties.PURPOSE_SIGN)
                .setDigests(KeyProperties.DIGEST_SHA256)
                .setSignaturePaddings(KeyProperties.SIGNATURE_PADDING_RSA_PKCS1)
                .setUserAuthenticationRequired(true)
                .setUserAuthenticationParameters(
                    AUTH_SECONDS,
                    KeyProperties.AUTH_BIOMETRIC_STRONG or KeyProperties.AUTH_DEVICE_CREDENTIAL,
                )
                .build()
            // setEntry replaces the alias: a failed import keeps the old key.
            val ks = keyStore()
            ks.setEntry(ALIAS, KeyStore.PrivateKeyEntry(key, arrayOf(certificate)), protection)
        } finally {
            pkcs8.fill(0)
        }
    }

    /** The self-signed certificate the Keystore made for the key, PEM encoded. */
    private fun certificatePem(): String {
        val cert = keyStore().getCertificate(ALIAS)
            ?: throw IllegalStateException("no key")
        val body = Base64.getMimeEncoder(64, "\n".toByteArray()).encodeToString(cert.encoded)
        return "-----BEGIN CERTIFICATE-----\n$body\n-----END CERTIFICATE-----\n"
    }

    private fun sign(data: ByteArray): ByteArray {
        val key = keyStore().getKey(ALIAS, null) as PrivateKey
        return Signature.getInstance("SHA256withRSA").run {
            initSign(key)
            update(data)
            sign()
        }
    }

    /** Fingerprint prompt with the phone code as a fallback; opens the 30 s window. */
    private fun authenticate(onSuccess: () -> Unit, onDenied: (String) -> Unit) {
        val prompt = BiometricPrompt(
            activity,
            ContextCompat.getMainExecutor(activity),
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(r: BiometricPrompt.AuthenticationResult) =
                    onSuccess()

                override fun onAuthenticationError(code: Int, message: CharSequence) =
                    onDenied(message.toString())
            },
        )
        val info = BiometricPrompt.PromptInfo.Builder()
            .setTitle(activity.getString(R.string.bank_auth_title))
            .setAllowedAuthenticators(BIOMETRIC_STRONG or DEVICE_CREDENTIAL)
            .build()
        prompt.authenticate(info)
    }
}
