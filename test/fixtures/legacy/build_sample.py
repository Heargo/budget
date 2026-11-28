#!/usr/bin/env python3
"""Builds sample.mmbackup, a synthetic backup shaped like the old app's file.

Run: python3 -I test/fixtures/legacy/build_sample.py
Standard library only (sqlite3 + zipfile). Synthetic data only: nothing here
comes from a real backup. The container is 8 bytes 0x08, then a zip holding
`backup_meta` (JSON) and `MyFinance.db` (SQLite).
"""
import hashlib
import io
import json
import os
import sqlite3
import tempfile
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))

SCHEMA = """
CREATE TABLE account (uid TEXT PRIMARY KEY, title TEXT, icon TEXT, color INTEGER,
  currencyCode TEXT, isActive INTEGER, isArchived INTEGER, ignoreInBalance INTEGER,
  position INTEGER, comment TEXT, isRemoved INTEGER DEFAULT 0);
CREATE TABLE account_balance (uid TEXT PRIMARY KEY, value INTEGER);
CREATE TABLE category (uid TEXT PRIMARY KEY, title TEXT, type TEXT, icon TEXT,
  color INTEGER, limitAmount INTEGER, isArchived INTEGER, position INTEGER,
  isRemoved INTEGER DEFAULT 0);
CREATE TABLE "transaction" (uid TEXT PRIMARY KEY, type TEXT,
  amountInAccountCurrency INTEGER, accountCurrencyCode TEXT, date TEXT,
  comment TEXT, isRemoved INTEGER DEFAULT 0);
CREATE TABLE transfer (uid TEXT PRIMARY KEY, fromAmount INTEGER,
  fromCurrencyCode TEXT, toAmount INTEGER, toCurrencyCode TEXT, date TEXT,
  comment TEXT, isRemoved INTEGER DEFAULT 0);
CREATE TABLE sync_link (entityType TEXT, entityUid TEXT, otherType TEXT,
  otherUid TEXT, isRemoved INTEGER DEFAULT 0);
CREATE TABLE reminding (uid TEXT PRIMARY KEY, title TEXT, text TEXT, period TEXT,
  transactionType TEXT, startDate TEXT, endDate TEXT, enabled INTEGER,
  amount INTEGER, remindingType TEXT, addAutomatically INTEGER,
  isRemoved INTEGER DEFAULT 0);
CREATE TABLE user_profile (uid TEXT PRIMARY KEY, email TEXT, name TEXT, token TEXT);
CREATE TABLE sync_state (key TEXT PRIMARY KEY, value TEXT);
CREATE TABLE colors (uid TEXT PRIMARY KEY, value INTEGER);
CREATE TABLE rates (code TEXT PRIMARY KEY, rate REAL);
"""

BLUE, GREEN, RED, GREY = 0xFF2196F3, 0xFF4CAF50, 0xFFF44336, 0xFF9E9E9E


def populate(db):
    db.executescript(SCHEMA)
    db.executemany(
        'INSERT INTO account VALUES (?,?,?,?,?,?,?,?,?,?,?)',
        [
            # The default account has an empty title.
            ('main', '', 'wallet', BLUE, 'EUR', 1, 0, 0, 0, '', 0),
            ('acc-savings', 'Livret Test', 'piggy_bank', GREEN, 'EUR', 1, 0, 0, 1, '', 0),
            # Inactive, no operation.
            ('acc-old', 'Vieux compte', 'wallet', GREY, 'EUR', 0, 0, 0, 2, '', 0),
            ('acc-gone', 'Supprime', 'wallet', GREY, 'EUR', 1, 0, 0, 3, '', 1),
        ],
    )
    db.executemany(
        'INSERT INTO account_balance VALUES (?,?)',
        [('main', 123456), ('acc-savings', 15000), ('acc-old', 0)],
    )
    db.executemany(
        'INSERT INTO category VALUES (?,?,?,?,?,?,?,?,?)',
        [
            ('cat-food', 'Nourriture', 'Expense', 'products', RED, 25000, 0, 0, 0),
            ('cat-move', 'Deplacements', 'Expense', 'transport', BLUE, 0, 0, 1, 0),
            ('cat-pay', 'Paie', 'Income', 'present', GREEN, 0, 0, 2, 0),
            ('cat-gone', 'Efface', 'Expense', 'cafe', GREY, 0, 0, 3, 1),
        ],
    )
    db.executemany(
        'INSERT INTO "transaction" VALUES (?,?,?,?,?,?,?)',
        [
            ('t1', 'Expense', 1250, 'EUR', '2026-11-03', 'Marche', 0),
            ('t2', 'Expense', 4500, 'EUR', '2026-11-10', 'Plein', 0),
            ('t3', 'Income', 200000, 'EUR', '2026-11-01', 'Paie de novembre', 0),
            ('t4', 'Expense', 800, 'EUR', '2026-10-15', 'Snack', 0),
            # Only a removed link: no category.
            ('t5', 'Expense', 999, 'EUR', '2026-11-12', 'Divers', 0),
            # Foreign currency: rejected.
            ('t6', 'Expense', 1500, 'USD', '2026-11-14', 'Cinema', 0),
            # Removed row.
            ('t7', 'Expense', 777, 'EUR', '2026-11-15', 'Efface', 1),
        ],
    )
    db.executemany(
        'INSERT INTO transfer VALUES (?,?,?,?,?,?,?,?)',
        [
            # toAmount and toCurrencyCode null, as in the real backups: same
            # amount and currency on both sides.
            ('tr1', 10000, 'EUR', None, None, '2026-11-05', 'Epargne', 0),
            ('tr2', 5000, 'EUR', 5000, 'EUR', '2026-11-20', '', 0),
            ('tr3', 3000, 'EUR', None, 'EUR', '2026-11-21', 'Efface', 1),
        ],
    )
    db.executemany(
        'INSERT INTO reminding VALUES (?,?,?,?,?,?,?,?,?,?,?,?)',
        [
            ('r1', 'Loyer', 'Loyer test', 'Month', 'Expense', '2026-01-05', None,
             1, 65000, 'regularPayments', 1, 0),
            # Empty text: the title is the label. Disabled.
            ('r2', 'Prime', '', 'Quarter', 'Income', '2026-03-01', '2027-12-31',
             0, 12000, 'regularPayments', 0, 0),
            # A simple reminder: ignored.
            ('r3', 'Appeler', 'Appeler le notaire', 'Week', 'Expense', '2026-11-01',
             None, 1, 0, 'reminding', 0, 0),
            # Removed payment.
            ('r4', 'Ancien', 'Ancien abonnement', 'Year', 'Expense', '2025-01-01',
             None, 1, 9900, 'regularPayments', 0, 1),
        ],
    )
    L = lambda e, u, ot, ou, rm=0: (e, u, ot, ou, rm)
    db.executemany(
        'INSERT INTO sync_link VALUES (?,?,?,?,?)',
        [
            L('Transaction', 't1', 'Account', 'main'),
            L('Transaction', 't1', 'Category', 'cat-food'),
            # Removed link: t1 is not in cat-move.
            L('Transaction', 't1', 'Category', 'cat-move', 1),
            L('Transaction', 't2', 'Account', 'main'),
            L('Transaction', 't2', 'Category', 'cat-move'),
            L('Transaction', 't3', 'Account', 'main'),
            L('Transaction', 't3', 'Category', 'cat-pay'),
            L('Transaction', 't4', 'Account', 'acc-savings'),
            L('Transaction', 't4', 'Category', 'cat-food'),
            L('Transaction', 't5', 'Account', 'main'),
            L('Transaction', 't5', 'Category', 'cat-food', 1),
            L('Transaction', 't6', 'Account', 'main'),
            L('Transaction', 't6', 'Category', 'cat-food'),
            L('Transaction', 't7', 'Account', 'main'),
            L('Transfer', 'tr1', 'FromAccount', 'main'),
            L('Transfer', 'tr1', 'ToAccount', 'acc-savings'),
            L('Transfer', 'tr2', 'FromAccount', 'main'),
            L('Transfer', 'tr2', 'ToAccount', 'acc-savings'),
            L('Transfer', 'tr3', 'FromAccount', 'main'),
            L('Transfer', 'tr3', 'ToAccount', 'acc-savings'),
            L('Reminding', 'r1', 'Account', 'main'),
            L('Reminding', 'r1', 'Category', 'cat-move'),
            L('Reminding', 'r2', 'Account', 'acc-savings'),
            L('Reminding', 'r2', 'Category', 'cat-pay'),
        ],
    )
    # Tables the reader must never touch: invented values.
    db.execute("INSERT INTO user_profile VALUES ('u1','jane@example.invalid','Jane Doe','not-a-token')")
    db.execute("INSERT INTO sync_state VALUES ('cursor','0')")
    db.execute("INSERT INTO colors VALUES ('c1', 4278190080)")
    db.execute("INSERT INTO rates VALUES ('USD', 1.1)")


def main():
    with tempfile.TemporaryDirectory() as tmp:
        path = os.path.join(tmp, 'MyFinance.db')
        db = sqlite3.connect(path)
        populate(db)
        db.commit()
        db.close()
        with open(path, 'rb') as f:
            db_bytes = f.read()
    meta = json.dumps({'version': 1, 'hash': hashlib.sha256(db_bytes).hexdigest()})
    out = os.path.join(HERE, 'sample.mmbackup')
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, 'w', zipfile.ZIP_DEFLATED) as z:
        for name, data in (('backup_meta', meta.encode()), ('MyFinance.db', db_bytes)):
            info = zipfile.ZipInfo(name, date_time=(2026, 11, 27, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, data)
    # Zip offsets are relative to the zip start, as in the real file.
    with open(out, 'wb') as f:
        f.write(b'\x08' * 8 + buf.getvalue())


if __name__ == '__main__':
    main()
