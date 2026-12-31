import 'package:cloud_firestore/cloud_firestore.dart';

class HomeProvider {
  final FirebaseFirestore firebaseFirestore;

  HomeProvider({required this.firebaseFirestore});

  Future<void> updateDataFirestore(String collectionPath, String path, Map<String, String> dataNeedUpdate) {
    if (collectionPath.trim().isEmpty || path.trim().isEmpty) {
      return Future.value();
    }
    return firebaseFirestore.collection(collectionPath).doc(path).update(dataNeedUpdate);
  }
}
