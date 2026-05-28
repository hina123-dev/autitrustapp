import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DoctorProfilePrefs {
  static const String _kName = "doctor_name";
  static const String _kEmail = "doctor_email";
  static const String _kSpecialty = "doctor_specialty";
  static const String _kExp = "doctor_exp";
  static const String _kPatients = "doctor_patients";
  static const String _kRating = "doctor_rating";
  static const String _kAbout = "doctor_about";
  static const String _kImagePath = "doctor_image_path";

  static String _key(String uid, String base) => "${base}_$uid";

  static Future<DoctorProfileData> load(String uid) async {
    final prefs = await SharedPreferences.getInstance();

    return DoctorProfileData(
      name: prefs.getString(_key(uid, _kName)) ?? "",
      email: prefs.getString(_key(uid, _kEmail)) ?? "",
      specialty: prefs.getString(_key(uid, _kSpecialty)) ?? "",
      expYears: prefs.getString(_key(uid, _kExp)) ?? "",
      patients: prefs.getString(_key(uid, _kPatients)) ?? "",
      rating: prefs.getString(_key(uid, _kRating)) ?? "",
      about: prefs.getString(_key(uid, _kAbout)) ?? "",
      imagePath: prefs.getString(_key(uid, _kImagePath)),
    );
  }

  static Future<void> save(String uid, DoctorProfileData data) async {
    final prefs = await SharedPreferences.getInstance();

    final name = data.name.trim();
    final email = data.email.trim();
    final specialty = data.specialty.trim();
    final expYears = data.expYears.trim();
    final patients = data.patients.trim();
    final rating = data.rating.trim();
    final about = data.about.trim();
    final imagePath = data.imagePath?.trim();

    await prefs.setString(_key(uid, _kName), name);
    await prefs.setString(_key(uid, _kEmail), email);
    await prefs.setString(_key(uid, _kSpecialty), specialty);
    await prefs.setString(_key(uid, _kExp), expYears);
    await prefs.setString(_key(uid, _kPatients), patients);
    await prefs.setString(_key(uid, _kRating), rating);
    await prefs.setString(_key(uid, _kAbout), about);

    if (imagePath != null && imagePath.isNotEmpty) {
      await prefs.setString(_key(uid, _kImagePath), imagePath);
    } else {
      await prefs.remove(_key(uid, _kImagePath));
    }

    await FirebaseFirestore.instance.collection("users").doc(uid).set({
      "name": name,
      "email": email,
      "role": "doctor",
      "specialty": specialty,
      "expYears": expYears,
      "patients": patients,
      "rate": rating,
      "about": about,
      "doctorImagePath": imagePath,
      "updatedAt": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<void> clear(String uid) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_key(uid, _kName));
    await prefs.remove(_key(uid, _kEmail));
    await prefs.remove(_key(uid, _kSpecialty));
    await prefs.remove(_key(uid, _kExp));
    await prefs.remove(_key(uid, _kPatients));
    await prefs.remove(_key(uid, _kRating));
    await prefs.remove(_key(uid, _kAbout));
    await prefs.remove(_key(uid, _kImagePath));

    await FirebaseFirestore.instance.collection("users").doc(uid).set({
      "specialty": "",
      "expYears": "",
      "patients": "",
      "rate": "",
      "about": "",
      "doctorImagePath": null,
      "updatedAt": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Map<String, String> toMap(DoctorProfileData data) {
    return {
      "name": data.name,
      "email": data.email,
      "specialty": data.specialty,
      "expYears": data.expYears,
      "patients": data.patients,
      "rate": data.rating,
      "about": data.about,
      "imagePath": data.imagePath ?? "",
    };
  }
}

class DoctorProfileData {
  final String name;
  final String email;
  final String specialty;
  final String expYears;
  final String patients;
  final String rating;
  final String about;
  final String? imagePath;

  const DoctorProfileData({
    required this.name,
    required this.email,
    required this.specialty,
    required this.expYears,
    required this.patients,
    required this.rating,
    required this.about,
    this.imagePath,
  });

  DoctorProfileData copyWith({
    String? name,
    String? email,
    String? specialty,
    String? expYears,
    String? patients,
    String? rating,
    String? about,
    String? imagePath,
  }) {
    return DoctorProfileData(
      name: name ?? this.name,
      email: email ?? this.email,
      specialty: specialty ?? this.specialty,
      expYears: expYears ?? this.expYears,
      patients: patients ?? this.patients,
      rating: rating ?? this.rating,
      about: about ?? this.about,
      imagePath: imagePath ?? this.imagePath,
    );
  }
}