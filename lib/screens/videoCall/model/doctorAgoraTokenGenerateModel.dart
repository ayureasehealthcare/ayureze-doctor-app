class VideoCallModel {
  VideoCallModel({
    dynamic msg,
    Data? data,
    bool? success,
  }) {
    _msg = msg;
    _data = data;
    _success = success;
  }

  VideoCallModel.fromJson(dynamic json) {
    _msg = json['msg'];
    _data = json['data'] != null ? Data.fromJson(json['data']) : null;
    _success = json['success'];
  }

  dynamic _msg;
  Data? _data;
  bool? _success;

  dynamic get msg => _msg;

  Data? get data => _data;

  bool? get success => _success;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['msg'] = _msg;
    if (_data != null) {
      map['data'] = _data?.toJson();
    }
    map['success'] = _success;
    return map;
  }
}

class Data {
  Data({
    String? token,
    String? cn,
    dynamic uid,
    String? tokenUid,
  }) {
    _token = token;
    _cn = cn;
    _uid = uid;
    _tokenUid = tokenUid;
  }

  Data.fromJson(dynamic json) {
    _token = json['token'];
    _cn = json['cn'];
    // ayureze-core: the doctor's own Agora uid and a token bound to it.
    _uid = json['uid'];
    _tokenUid = json['token_uid'] is String ? json['token_uid'] : null;
  }

  String? _token;
  String? _cn;
  dynamic _uid;
  String? _tokenUid;

  String? get token => _token;

  String? get cn => _cn;

  dynamic get uid => _uid;

  String? get tokenUid => _tokenUid;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['token'] = _token;
    map['cn'] = _cn;
    if (_uid != null) map['uid'] = _uid;
    if (_tokenUid != null) map['token_uid'] = _tokenUid;
    return map;
  }
}
