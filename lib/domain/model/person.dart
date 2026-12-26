/// One of the two persons of a joint account. An empty [name] is shown as
/// « Moi » or « L'autre ».
class Person {
  const Person({required this.id, required this.name});

  final String id;
  final String name;
}
