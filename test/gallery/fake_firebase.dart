// Hand-written Firebase fakes for the screen gallery (no extra packages):
// a mocked Firebase core app, a signed-out FirebaseAuth, and an in-memory
// Firestore that answers the chat queries with fixed documents.
// ignore_for_file: subtype_of_sealed_class, depend_on_referenced_packages
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

bool _firebaseReady = false;

/// Firebase.initializeApp against the core mocks, and a FirebaseAuth with
/// nobody signed in (so FirebaseAuth.instance.currentUser is null).
Future<void> setupGalleryFirebase() async {
  if (_firebaseReady) return;
  _firebaseReady = true;
  setupFirebaseCoreMocks();
  await Firebase.initializeApp();
  FirebaseAuthPlatform.instance = _FakeAuthPlatform();
}

class _FakeAuthPlatform extends FirebaseAuthPlatform
    with MockPlatformInterfaceMixin {
  _FakeAuthPlatform() : super();
  @override
  FirebaseAuthPlatform delegateFor({required FirebaseApp app}) => this;
  @override
  FirebaseAuthPlatform setInitialValues(
          {PigeonUserDetails? currentUser, String? languageCode}) =>
      this;
  @override
  UserPlatform? get currentUser => null;
  @override
  set currentUser(UserPlatform? userPlatform) {}
}

/// The FirebaseAuth the chat AuthProvider is built with (never used to sign in).
FirebaseAuth galleryAuth() => FirebaseAuth.instance;

/// In-memory Firestore: [data] maps a collection path ("users",
/// `messages/<group>/<group>`) to its documents (id -> fields).
class FakeFirestore implements FirebaseFirestore {
  final Map<String, Map<String, Map<String, dynamic>>> data;
  FakeFirestore(this.data);

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      FakeQuery(this, path);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeQuery implements CollectionReference<Map<String, dynamic>> {
  final FakeFirestore store;
  @override
  final String path;
  final List<bool Function(Map<String, dynamic>)> filters;
  final String? orderField;
  final bool descending;
  final int? max;
  FakeQuery(this.store, this.path,
      {this.filters = const [],
      this.orderField,
      this.descending = false,
      this.max});

  FakeQuery _copy(
          {List<bool Function(Map<String, dynamic>)>? filters,
          String? orderField,
          bool? descending,
          int? max}) =>
      FakeQuery(store, path,
          filters: filters ?? this.filters,
          orderField: orderField ?? this.orderField,
          descending: descending ?? this.descending,
          max: max ?? this.max);

  @override
  String get id => path.split('/').last;

  @override
  Query<Map<String, dynamic>> limit(int limit) => _copy(max: limit);

  @override
  Query<Map<String, dynamic>> orderBy(Object field,
          {bool descending = false}) =>
      _copy(orderField: '$field', descending: descending);

  @override
  Query<Map<String, dynamic>> where(Object field,
          {Object? isEqualTo,
          Object? isNotEqualTo,
          Object? isLessThan,
          Object? isLessThanOrEqualTo,
          Object? isGreaterThan,
          Object? isGreaterThanOrEqualTo,
          Object? arrayContains,
          Iterable<Object?>? arrayContainsAny,
          Iterable<Object?>? whereIn,
          Iterable<Object?>? whereNotIn,
          bool? isNull}) =>
      _copy(filters: [
        ...filters,
        (d) => isEqualTo == null || d['$field'] == isEqualTo,
      ]);

  List<FakeDoc> _docs() {
    final docs = (store.data[path] ?? const {})
        .entries
        .where((e) => filters.every((f) => f(e.value)))
        .map((e) => FakeDoc(e.key, e.value))
        .toList();
    if (orderField != null) {
      docs.sort((a, b) =>
          '${a.fields[orderField]}'.compareTo('${b.fields[orderField]}'));
      if (descending) {
        final r = docs.reversed.toList();
        docs
          ..clear()
          ..addAll(r);
      }
    }
    return max == null ? docs : docs.take(max!).toList();
  }

  @override
  Stream<QuerySnapshot<Map<String, dynamic>>> snapshots(
          {bool includeMetadataChanges = false,
          ListenSource source = ListenSource.defaultSource}) =>
      Stream.value(FakeSnapshot(_docs()));

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get(
          [GetOptions? options]) async =>
      FakeSnapshot(_docs());

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) =>
      FakeDocRef(store, '${this.path}/${path ?? 'new'}');

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeDocRef implements DocumentReference<Map<String, dynamic>> {
  final FakeFirestore store;
  @override
  final String path;
  FakeDocRef(this.store, this.path);

  @override
  String get id => path.split('/').last;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      FakeQuery(store, '$path/$collectionPath');

  @override
  Future<void> update(Map<Object, Object?> data) async {}
  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeSnapshot implements QuerySnapshot<Map<String, dynamic>> {
  @override
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs;
  FakeSnapshot(this.docs);
  @override
  int get size => docs.length;
  @override
  List<DocumentChange<Map<String, dynamic>>> get docChanges => const [];
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeDoc implements QueryDocumentSnapshot<Map<String, dynamic>> {
  @override
  final String id;
  final Map<String, dynamic> fields;
  FakeDoc(this.id, this.fields);
  @override
  Map<String, dynamic> data() => fields;
  @override
  bool get exists => true;
  @override
  dynamic get(Object field) {
    if (!fields.containsKey('$field')) {
      throw StateError('field does not exist within the DocumentSnapshot');
    }
    return fields['$field'];
  }

  @override
  dynamic operator [](Object field) => get(field);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
