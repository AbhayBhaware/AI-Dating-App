import 'package:flutter/material.dart';

class Character {
  final String id;
  final String name;
  final String tagline;
  final String bio;
  final Color color;

  const Character({
    required this.id,
    required this.name,
    required this.tagline,
    required this.bio,
    required this.color,
  });
}
