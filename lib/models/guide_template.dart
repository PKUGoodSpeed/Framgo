import 'dart:convert';
import 'package:flutter/services.dart';

class GuideShape {
  final String type;
  final Map<String, dynamic> params;

  GuideShape({required this.type, required this.params});

  factory GuideShape.fromJson(Map<String, dynamic> json) {
    return GuideShape(
      type: json['type'] as String,
      params: json,
    );
  }
}

class GuideTemplate {
  final String id;
  final String name;
  final String category;
  final String description;
  final List<GuideShape> shapes;

  GuideTemplate({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.shapes,
  });

  factory GuideTemplate.fromJson(Map<String, dynamic> json) {
    final shapeList = (json['shapes'] as List<dynamic>)
        .map((e) => GuideShape.fromJson(e as Map<String, dynamic>))
        .toList();
    return GuideTemplate(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      description: json['description'] as String? ?? '',
      shapes: shapeList,
    );
  }

  static Future<List<GuideTemplate>> loadDefaults() async {
    final raw = await rootBundle
        .loadString('assets/templates/default_templates.json');
    final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => GuideTemplate.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
