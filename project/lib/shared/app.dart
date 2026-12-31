import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import '../data/database.dart';
import '../domain/countries.dart';
import '../domain/language.dart';

late AppDatabase db;
late Directory photosDir;

/// دولة المستخدم الحالية، وتُضبط قبل عرض أي شاشة تحتاج العملة.
late Country country;

void showMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

Future<bool> confirm(BuildContext context, String question, String action) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(question),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('إلغاء', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
        ],
      ),
    ) ??
    false;

/// شاشة قص الصورة وتدويرها. تعيد مسار الصورة الجديدة، أو null عند الإلغاء.
Future<String?> cropPhoto(String path, {String? title, int maxSize = 1024}) async {
  final result = await ImageCropper().cropImage(
    sourcePath: path,
    maxWidth: maxSize,
    maxHeight: maxSize,
    uiSettings: [
      AndroidUiSettings(
        toolbarTitle: title ?? tr('قص الصورة', 'Crop photo'),
        toolbarColor: const Color(0xFF1B7F3B),
        toolbarWidgetColor: Colors.white,
        activeControlsWidgetColor: const Color(0xFF1B7F3B),
        statusBarLight: false,
        lockAspectRatio: false,
        initAspectRatio: CropAspectRatioPreset.original,
      ),
    ],
  );
  return result?.path;
}

Future<String> _store(String path) async {
  final name = '${DateTime.now().microsecondsSinceEpoch}.jpg';
  await File(path).copy(p.join(photosDir.path, name));
  return name;
}

/// يلتقط صورة ويعرض قصها، ثم يحفظها في مجلد التطبيق ويعيد اسم الملف.
Future<String?> pickPhoto(ImageSource source) async {
  final file = await ImagePicker().pickImage(source: source, maxWidth: 2000, maxHeight: 2000);
  if (file == null) return null;
  final cropped = await cropPhoto(file.path);
  return cropped == null ? null : _store(cropped);
}

/// يحرر صورة محفوظة ويعيد اسم النسخة الجديدة، والأصل يبقى كما هو.
Future<String?> editPhoto(String name) async {
  final cropped = await cropPhoto(p.join(photosDir.path, name));
  return cropped == null ? null : _store(cropped);
}

/// يحفظ نسخة مصغرة من صورة حُللت، ويعيد اسم الملف أو null إذا تعذرت قراءتها.
Future<String?> saveAnalyzedPhoto(String path) async {
  final bytes = await File(path).readAsBytes();
  final small = await Isolate.run(() {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;
    final image = img.bakeOrientation(decoded);
    final scale = min(1.0, 1024 / max(image.width, image.height));
    return img.encodeJpg(
        img.copyResize(image,
            width: (image.width * scale).round(), interpolation: img.Interpolation.average),
        quality: 80);
  });
  if (small == null) return null;
  final name = '${DateTime.now().microsecondsSinceEpoch}.jpg';
  await File(p.join(photosDir.path, name)).writeAsBytes(small);
  return name;
}

Future<void> deletePhoto(String? name) async {
  if (name == null) return;
  final file = File(p.join(photosDir.path, name));
  if (await file.exists()) await file.delete();
}

class SavedPhoto extends StatelessWidget {
  const SavedPhoto(this.name,
      {super.key, required this.size, this.icon = Icons.shopping_basket_outlined});
  final String? name;
  final double size;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Icon(icon, size: size / 2),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: name == null
          ? placeholder
          : Image.file(File(p.join(photosDir.path, name!)),
              width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, _, _) => placeholder),
    );
  }
}

/// أزرار التصوير والاختيار من المعرض.
class PhotoButtons extends StatelessWidget {
  const PhotoButtons({super.key, required this.cameraLabel, required this.onPhoto});
  final String cameraLabel;
  final ValueChanged<String> onPhoto;

  Future<void> _pick(BuildContext context, ImageSource source) async {
    try {
      final photo = await pickPhoto(source);
      if (photo != null && context.mounted) onPhoto(photo);
    } catch (_) {
      if (context.mounted) {
        showMessage(context, tr('تعذر التقاط الصورة. تأكد من السماح باستخدام الكاميرا.', 'Could not take the photo. Make sure the camera is allowed.'));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.center,
        children: [
          TextButton.icon(
            onPressed: () => _pick(context, ImageSource.camera),
            icon: const Icon(Icons.photo_camera),
            label: Text(cameraLabel),
          ),
          TextButton.icon(
            onPressed: () => _pick(context, ImageSource.gallery),
            icon: const Icon(Icons.photo_library),
            label: Text(tr('من المعرض', 'From gallery')),
          ),
        ],
      );
}

/// حقل المتجر: كتابة حرة مع اقتراح المتاجر المحفوظة.
class StoreField extends StatelessWidget {
  const StoreField(
      {super.key,
      required this.controller,
      required this.focusNode,
      required this.stores,
      this.label});
  final TextEditingController controller;
  final FocusNode focusNode;
  final List<String> stores;
  final String? label;

  @override
  Widget build(BuildContext context) => RawAutocomplete<String>(
        textEditingController: controller,
        focusNode: focusNode,
        optionsBuilder: (v) {
          // النص المطابق لمتجر محفوظ يعرض القائمة كلها لتسهيل التغيير.
          final text = v.text.trim();
          if (text.isEmpty || stores.contains(text)) return stores;
          return stores.where((s) => s.contains(text));
        },
        fieldViewBuilder: (_, controller, focus, _) => TextFormField(
          controller: controller,
          focusNode: focus,
          decoration: InputDecoration(labelText: label ?? tr('المتجر', 'Store'), prefixIcon: const Icon(Icons.storefront)),
          validator: (v) => v!.trim().isEmpty ? tr('اكتب اسم المتجر', 'Enter the store name') : null,
        ),
        optionsViewBuilder: (_, onSelected, options) => Align(
          alignment: AlignmentDirectional.topStart,
          child: Material(
            elevation: 4,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200, maxWidth: 320),
              child: ListView(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                children: [
                  for (final o in options) ListTile(title: Text(o), onTap: () => onSelected(o)),
                ],
              ),
            ),
          ),
        ),
      );
}
