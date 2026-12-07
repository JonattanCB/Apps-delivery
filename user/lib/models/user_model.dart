import 'json_value.dart';

class UserModel {
  UserModel.fromJson(dynamic source) : json = object(source);
  final Json json;
  String get id => string(json['id']);
  String get name => string(json['name']);
  String get email => string(json['email']);
  double get wallet => number(json['wallet']);
}
