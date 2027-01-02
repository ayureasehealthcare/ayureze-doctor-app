class AppointmentHistory {
  bool? success;
  Data? data;

  AppointmentHistory({this.success, this.data});

  AppointmentHistory.fromJson(Map<String, dynamic> json) {
    success = json['success'];
    data = json['data'] != null ? new Data.fromJson(json['data']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['success'] = this.success;
    if (this.data != null) {
      data['data'] = this.data!.toJson();
    }
    return data;
  }
}

class Data {
  List<UpcomingAppointment>? upcomingAppointment;
  List<PastAppointment>? pastAppointment;

  Data({this.upcomingAppointment, this.pastAppointment});

  Data.fromJson(Map<String, dynamic> json) {
    if (json['upcoming_appointment'] != null) {
      upcomingAppointment = <UpcomingAppointment>[];
      json['upcoming_appointment'].forEach((v) {
        upcomingAppointment!.add(new UpcomingAppointment.fromJson(v));
      });
    }
    if (json['past_appointment'] != null) {
      pastAppointment = <PastAppointment>[];
      json['past_appointment'].forEach((v) {
        pastAppointment!.add(new PastAppointment.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    if (this.upcomingAppointment != null) {
      data['upcoming_appointment'] = this.upcomingAppointment!.map((v) => v.toJson()).toList();
    }
    if (this.pastAppointment != null) {
      data['past_appointment'] = this.pastAppointment!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class UpcomingAppointment {
  int? id;
  String? date;
  String? time;
  int? userId;
  int? hospitalId;
  String? patientAddress;
  String? patientName;
  String? appointmentStatus;
  String? treatment;
  String? doctorName;
  int? rate;
  int? review;
  User? user;
  Hospital? hospital;

  UpcomingAppointment({this.id, this.date, this.time, this.userId, this.hospitalId, this.patientAddress, this.patientName, this.appointmentStatus, this.treatment, this.doctorName, this.rate, this.review, this.user, this.hospital});

  UpcomingAppointment.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    date = json['date'];
    time = json['time'];
    userId = json['user_id'];
    hospitalId = json['hospital_id'];
    patientAddress = json['patient_address'];
    patientName = json['patient_name'];
    appointmentStatus = json['appointment_status'];
    treatment = json['treatment'];
    doctorName = json['doctor_name'];
    rate = json['rate'];
    review = json['review'];
    user = json['user'] != null ? new User.fromJson(json['user']) : null;
    hospital = json['hospital'] != null ? new Hospital.fromJson(json['hospital']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['date'] = this.date;
    data['time'] = this.time;
    data['user_id'] = this.userId;
    data['hospital_id'] = this.hospitalId;
    data['patient_address'] = this.patientAddress;
    data['patient_name'] = this.patientName;
    data['appointment_status'] = this.appointmentStatus;
    data['treatment'] = this.treatment;
    data['doctor_name'] = this.doctorName;
    data['rate'] = this.rate;
    data['review'] = this.review;
    if (this.user != null) {
      data['user'] = this.user!.toJson();
    }
    if (this.hospital != null) {
      data['hospital'] = this.hospital!.toJson();
    }
    return data;
  }
}

class PastAppointment {
  int? id;

  /// Why the visit was cancelled, when the server sends it (core's history
  /// does not yet; see [hasCancelInfo]).
  String? cancelReason;

  /// Who cancelled it ("user" / "doctor"); null with [hasCancelInfo] means
  /// nobody did: the server's automatic cancel.
  String? cancelBy;

  /// Whether the reply carried `cancel_by` at all. Without it the app can't
  /// tell an automatic cancel from a server that doesn't say.
  bool hasCancelInfo = false;
  String? date;
  String? time;
  int? userId;
  int? hospitalId;
  String? patientAddress;
  String? patientName;
  String? appointmentStatus;
  String? treatment;
  String? doctorName;
  int? rate;
  int? review;
  User? user;
  Hospital? hospital;

  PastAppointment({this.id, this.date, this.time, this.userId, this.hospitalId, this.patientAddress, this.patientName, this.appointmentStatus, this.treatment, this.doctorName, this.rate, this.review, this.user, this.hospital});

  PastAppointment.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    date = json['date'];
    time = json['time'];
    userId = json['user_id'];
    hospitalId = json['hospital_id'];
    patientAddress = json['patient_address'];
    patientName = json['patient_name'];
    appointmentStatus = json['appointment_status'];
    treatment = json['treatment'];
    doctorName = json['doctor_name'];
    rate = json['rate'];
    review = json['review'];
    user = json['user'] != null ? new User.fromJson(json['user']) : null;
    hospital = json['hospital'] != null ? new Hospital.fromJson(json['hospital']) : null;
    final reason = json['cancel_reason'];
    cancelReason = reason is String && reason.trim().isNotEmpty ? reason.trim() : null;
    hasCancelInfo = json.containsKey('cancel_by');
    final by = json['cancel_by'];
    cancelBy = by is String && by.trim().isNotEmpty ? by.trim() : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['date'] = this.date;
    data['time'] = this.time;
    data['user_id'] = this.userId;
    data['hospital_id'] = this.hospitalId;
    data['patient_address'] = this.patientAddress;
    data['patient_name'] = this.patientName;
    data['appointment_status'] = this.appointmentStatus;
    data['treatment'] = this.treatment;
    data['doctor_name'] = this.doctorName;
    data['rate'] = this.rate;
    data['review'] = this.review;
    if (this.cancelReason != null) data['cancel_reason'] = this.cancelReason;
    if (this.hasCancelInfo) data['cancel_by'] = this.cancelBy;
    if (this.user != null) {
      data['user'] = this.user!.toJson();
    }
    if (this.hospital != null) {
      data['hospital'] = this.hospital!.toJson();
    }
    return data;
  }
}

class User {
  int? id;
  String? image;
  String? fullImage;

  /// The patient's chat id (Firebase uid), when the server has one.
  String? firebaseUid;

  User({this.id, this.image, this.fullImage, this.firebaseUid});

  User.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    image = json['image'];
    fullImage = json['fullImage'];
    final uid = json['firebase_uid'];
    firebaseUid = uid is String && uid.trim().isNotEmpty ? uid.trim() : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['image'] = this.image;
    data['fullImage'] = this.fullImage;
    if (this.firebaseUid != null) data['firebase_uid'] = this.firebaseUid;
    return data;
  }
}

class Hospital {
  int? id;
  String? name;
  String? address;

  Hospital({this.id, this.name, this.address});

  Hospital.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    address = json['address'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['name'] = this.name;
    data['address'] = this.address;
    return data;
  }
}
