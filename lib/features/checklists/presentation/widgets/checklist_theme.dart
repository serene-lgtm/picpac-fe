import 'package:flutter/material.dart';

const checklistTeal = Color(0xFF48B3AF);
const checklistLeaf = Color(0xFFA7E399);
const checklistGradientColors = [checklistTeal, checklistLeaf];
const checklistCardColor = Color(0xDDF1FFFB);
const checklistPrimary = Color(0xFF48B8B4);
const checklistMutedText = Color(0xFF8D9A9C);
const checklistPeach = Color(0xFFFEC7B4);
const checklistPink = Color(0xFFFC819E);
const checklistRose = Color(0xFFF7418F);

BoxDecoration checklistGradientDecoration() {
  return const BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: checklistGradientColors,
    ),
  );
}

String checklistDisplayDate(String value) {
  final date = DateTime.tryParse(value);
  if (date == null) return value;
  return '${date.year}年${date.month}月${date.day}日';
}

String checklistApiDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}
