import 'dart:convert';

/// A number the server may send as a number or as text.
int? _int(dynamic v) => v is int
    ? v
    : v is num
        ? v.toInt()
        : v is bool
            ? (v ? 1 : 0)
            : int.tryParse('${v ?? ''}'.trim());

/// Text the server may send as text, a number or (period_list) a list.
String? _text(dynamic v) => v == null
    ? null
    : v is String
        ? v
        : v is List || v is Map
            ? jsonEncode(v)
            : '$v';

class Workinghours {
  bool? success;
  List<Data>? data;
  String? msg;

  Workinghours({this.success, this.data, this.msg});

  Workinghours.fromJson(Map<String, dynamic> json) {
    // Read as the server sends it (Laravel or ayureze-core): a number may
    // come as text, period_list as text or as a list. A row that is not a
    // day is skipped rather than failing the whole week.
    final ok = json['success'];
    success = ok is bool ? ok : (ok == null ? null : _int(ok) == 1);
    final rows = json['data'];
    if (rows is List) {
      data = [
        for (final v in rows)
          if (v is Map) Data.fromJson(Map<String, dynamic>.from(v))
      ];
    } else if (rows == null && success == true) {
      // "No days" is an empty week, not a failure.
      data = [];
    }
    msg = json['msg'] is String ? json['msg'] : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['success'] = this.success;
    if (this.data != null) {
      data['data'] = this.data!.map((v) => v.toJson()).toList();
    }
    data['msg'] = this.msg;
    return data;
  }
}

class Data {
  int? id;
  int? doctorId;
  String? dayIndex;
  String? periodList;
  int? status;

  Data({this.id, this.doctorId, this.dayIndex, this.periodList, this.status});

  Data.fromJson(Map<String, dynamic> json) {
    id = _int(json['id']);
    doctorId = _int(json['doctor_id']);
    dayIndex = _text(json['day_index']);
    periodList = _text(json['period_list']);
    status = _int(json['status']);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = new Map<String, dynamic>();
    data['id'] = this.id;
    data['doctor_id'] = this.doctorId;
    data['day_index'] = this.dayIndex;
    data['period_list'] = this.periodList;
    data['status'] = this.status;
    return data;
  }
}
