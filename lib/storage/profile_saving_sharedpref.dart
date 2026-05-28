import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProfilePrefs {
  static const String _kChildName = "child_name";
  static const String _kChildAge = "child_age";
  static const String _kChildGender = "child_gender";
  static const String _kImagePath = "child_image_path";

  static String _key(String uid, String base) => "${base}_$uid";

  /// ✅ Defaults are EMPTY (PER USER)
  static Future<ProfileData> load(String uid) async {
    final prefs = await SharedPreferences.getInstance();

    return ProfileData(
      childName: prefs.getString(_key(uid, _kChildName)) ?? "",
      childAge: prefs.getString(_key(uid, _kChildAge)) ?? "",
      childGender: prefs.getString(_key(uid, _kChildGender)) ?? "",
      imagePath: prefs.getString(_key(uid, _kImagePath)),
    );
  }

  static Future<void> save(String uid, ProfileData data) async {
    final prefs = await SharedPreferences.getInstance();

    final childName = data.childName.trim();
    final childAge = data.childAge.trim();
    final childGender = data.childGender.trim();
    final path = data.imagePath?.trim();

    // ✅ 1. Save locally on parent device
    await prefs.setString(_key(uid, _kChildName), childName);
    await prefs.setString(_key(uid, _kChildAge), childAge);
    await prefs.setString(_key(uid, _kChildGender), childGender);

    if (path != null && path.isNotEmpty) {
      await prefs.setString(_key(uid, _kImagePath), path);
    } else {
      await prefs.remove(_key(uid, _kImagePath));
    }

    // ✅ 2. Save to Firestore also
    // Doctor side can read this using parentId.
    await FirebaseFirestore.instance.collection("users").doc(uid).set({
      "childName": childName,
      "childAge": childAge,
      "childGender": childGender,
      "childImagePath": path,
      "updatedAt": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<void> clear(String uid) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_key(uid, _kChildName));
    await prefs.remove(_key(uid, _kChildAge));
    await prefs.remove(_key(uid, _kChildGender));
    await prefs.remove(_key(uid, _kImagePath));

    // ✅ Also clear from Firestore
    await FirebaseFirestore.instance.collection("users").doc(uid).set({
      "childName": "",
      "childAge": "",
      "childGender": "",
      "childImagePath": null,
      "updatedAt": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}

class ProfileData {
  final String childName;
  final String childAge;
  final String childGender;
  final String? imagePath;

  const ProfileData({
    required this.childName,
    required this.childAge,
    required this.childGender,
    this.imagePath,
  });

  ProfileData copyWith({
    String? childName,
    String? childAge,
    String? childGender,
    String? imagePath,
  }) {
    return ProfileData(
      childName: childName ?? this.childName,
      childAge: childAge ?? this.childAge,
      childGender: childGender ?? this.childGender,
      imagePath: imagePath ?? this.imagePath,
    );
  }
}