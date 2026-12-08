import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../data/app_database.dart';
import '../models/studio_models.dart';
import '../services/composition_service.dart';

class StudioState extends ChangeNotifier {
  StudioState(this.database);
  final AppDatabase database;
  final _uuid = const Uuid();

  bool soundEffects = true;
  bool haptics = true;
  bool saveOriginals = false;
  bool preferFrontCamera = true;
  int exportQuality = 95;
  String exportFormat = 'jpeg';
  int captureTimer = 3;
  int shotCount = 4;
  String selectedTemplateId = 'classic_4';
  String selectedFilterName = 'Soft Pink';
  double filterIntensity = .75;
  String caption = '';
  List<String> stickerLayers = [];
  List<CaptureFrame> sessionFrames = [];
  List<Creation> creations = [];
  bool busy = false;
  String? errorMessage;

  BoothTemplate get selectedTemplate => BoothTemplate.byId(selectedTemplateId);
  BoothTemplate get compositionTemplate =>
      selectedTemplate.withFrameCount(shotCount);
  StudioFilter get selectedFilter => StudioFilter.byName(selectedFilterName);

  Future<void> load() async {
    await database.ensureSchema();
    final prefs = await SharedPreferences.getInstance();
    captureTimer = prefs.getInt('timer') ?? 3;
    shotCount = prefs.getInt('shots') ?? 4;
    selectedTemplateId = prefs.getString('template') ?? 'classic_4';
    selectedFilterName = prefs.getString('filter') ?? 'Soft Pink';
    filterIntensity = prefs.getDouble('filterIntensity') ?? .75;
    soundEffects = prefs.getBool('sound') ?? true;
    haptics = prefs.getBool('haptics') ?? true;
    saveOriginals = prefs.getBool('originals') ?? false;
    preferFrontCamera = prefs.getBool('frontCamera') ?? true;
    exportQuality = prefs.getInt('quality') ?? 95;
    exportFormat = prefs.getString('format') ?? 'jpeg';
    await refreshGallery();
    notifyListeners();
  }

  Future<void> refreshGallery() async {
    creations = await database.allCreations();
    notifyListeners();
  }

  Future<void> configure({
    String? templateId,
    String? filterName,
    int? timer,
    int? shots,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (templateId != null) {
      selectedTemplateId = templateId;
      await prefs.setString('template', templateId);
    }
    if (filterName != null) {
      selectedFilterName = filterName;
      await prefs.setString('filter', filterName);
    }
    if (timer != null) {
      captureTimer = timer;
      await prefs.setInt('timer', timer);
    }
    if (shots != null) {
      shotCount = shots;
      await prefs.setInt('shots', shots);
    }
    notifyListeners();
  }

  Future<void> setPreference(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
    switch (key) {
      case 'sound':
        soundEffects = value;
      case 'haptics':
        haptics = value;
      case 'originals':
        saveOriginals = value;
    }
    notifyListeners();
  }

  Future<void> setQuality(int value) async {
    exportQuality = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('quality', value);
    notifyListeners();
  }

  Future<void> setFormat(String format) async {
    exportFormat = format;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('format', format);
    notifyListeners();
  }

  Future<void> setCameraPreference(bool front) async {
    preferFrontCamera = front;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('frontCamera', front);
    notifyListeners();
  }

  Future<void> setFilterIntensity(double value) async {
    filterIntensity = value.clamp(0.0, 1.0);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('filterIntensity', filterIntensity);
    notifyListeners();
  }

  void setCaption(String value) {
    caption = value;
    notifyListeners();
  }

  void toggleSticker(String sticker) {
    if (stickerLayers.contains(sticker)) {
      stickerLayers = [...stickerLayers]..remove(sticker);
    } else {
      stickerLayers = [...stickerLayers, sticker];
    }
    notifyListeners();
  }

  Future<void> cleanupSessionFiles() async {
    if (saveOriginals) return;
    for (final frame in sessionFrames) {
      final file = File(frame.path);
      if (await file.exists()) await file.delete();
    }
  }

  void beginSession({bool notify = true}) {
    sessionFrames = [];
    caption = '';
    stickerLayers = [];
    errorMessage = null;
    if (notify) notifyListeners();
  }

  void addFrame(String path) {
    sessionFrames = [
      ...sessionFrames,
      CaptureFrame(path: path, createdAt: DateTime.now()),
    ];
    notifyListeners();
  }

  void replaceFrame(int index, String path) {
    if (index < 0 || index >= sessionFrames.length) return;
    sessionFrames = [...sessionFrames]
      ..[index] = CaptureFrame(path: path, createdAt: DateTime.now());
    notifyListeners();
  }

  void removeFrame(int index) {
    if (index < 0 || index >= sessionFrames.length) return;
    sessionFrames = [...sessionFrames]..removeAt(index);
    notifyListeners();
  }

  Future<File> saveComposition() async {
    busy = true;
    errorMessage = null;
    notifyListeners();
    try {
      final directory = await getApplicationDocumentsDirectory();
      final id = _uuid.v4();
      final extension = exportFormat == 'png' ? 'png' : 'jpg';
      final output = '${directory.path}/creations/$id.$extension';
      final result = await CompositionService.render(
        photoPaths: sessionFrames.map((frame) => frame.path).toList(),
        template: compositionTemplate,
        filter: selectedFilter,
        intensity: filterIntensity,
        outputPath: output,
        quality: exportQuality,
        format: exportFormat,
        caption: caption,
        stickers: stickerLayers,
      );
      await database.saveCreation(
        Creation(
          id: id,
          imagePath: result.path,
          templateId: selectedTemplateId,
          filterName: selectedFilterName,
          caption: caption,
          stickers: jsonEncode(stickerLayers),
          createdAt: DateTime.now(),
        ),
      );
      await refreshGallery();
      return result;
    } catch (error) {
      errorMessage = error.toString();
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> deleteCreation(Creation creation) async {
    await database.removeCreation(creation.id);
    final file = File(creation.imagePath);
    if (await file.exists()) await file.delete();
    await refreshGallery();
  }

  Future<void> clearGallery() async {
    for (final creation in creations) {
      final file = File(creation.imagePath);
      if (await file.exists()) await file.delete();
      await database.removeCreation(creation.id);
    }
    await refreshGallery();
  }
}
