import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../../data/database.dart';
import '../../shared/app.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

/// صور المنتج، ويمكن ربط كل صورة بمتجر.
class ProductGallery extends StatefulWidget {
  const ProductGallery({super.key, required this.product});
  final Product product;

  @override
  State<ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<ProductGallery> {
  late final _gallery = db.watchGallery(widget.product.id);

  Future<void> _added(String photo) async {
    final store = await _pickStore(context);
    await db.putGalleryPhoto(widget.product.id, photo, storeId: store?.id);
    if (widget.product.photo == null) await db.setMainPhoto(widget.product.id, photo);
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: _gallery,
        builder: (context, snapshot) {
          final saved = snapshot.data ?? const <GalleryPhoto>[];
          final main = widget.product.photo;
          final photos = [
            if (main != null && saved.every((g) => g.photo != main)) GalleryPhoto(main, null),
            ...saved,
          ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('صور المنتج (${photos.length})', 'Product photos (${photos.length})'), style: Theme.of(context).textTheme.titleMedium),
              PhotoButtons(cameraLabel: tr('صورة جديدة', 'New photo'), onPhoto: _added),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final g in photos)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 12),
                        child: InkWell(
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                  builder: (_) => _PhotoPage(widget.product.id, g, g.photo == main))),
                          child: SizedBox(
                            width: 104,
                            child: Column(
                              children: [
                                SavedPhoto(g.photo, size: 104),
                                Text(
                                  g.store?.name ?? (g.photo == main ? tr('الأساسية', 'Main') : tr('دون متجر', 'No store')),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      );
}

/// يعيد null عند اختيار «دون متجر» أو إغلاق القائمة.
Future<Store?> _pickStore(BuildContext context) async {
  final stores = await db.allStores();
  if (stores.isEmpty || !context.mounted) return null;
  return showDialog<Store>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(tr('من أي متجر هذه الصورة؟', 'Which store is this photo from?')),
      children: [
        for (final s in stores)
          SimpleDialogOption(onPressed: () => Navigator.pop(context, s), child: Text(s.name)),
        SimpleDialogOption(onPressed: () => Navigator.pop(context), child: Text(tr('دون متجر', 'No store'))),
      ],
    ),
  );
}

class _PhotoPage extends StatelessWidget {
  const _PhotoPage(this.productId, this.item, this.isMain);
  final int productId;
  final GalleryPhoto item;
  final bool isMain;

  Future<void> _edit(NavigatorState navigator) async {
    final edited = await editPhoto(item.photo);
    if (edited == null) return;
    await db.replacePhoto(productId, item.photo, edited);
    await deletePhoto(item.photo);
    navigator.pop();
  }

  Future<void> _delete(BuildContext context, NavigatorState navigator) async {
    if (!await confirm(context, tr('حذف هذه الصورة؟', 'Delete this photo?'), tr('حذف', 'Delete'))) return;
    await db.replacePhoto(productId, item.photo, null);
    await deletePhoto(item.photo);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    return Scaffold(
      appBar: AppBar(title: AppTitle(item.store?.name ?? tr('صورة المنتج', 'Product photo'))),
      body: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              maxScale: 5,
              child: Center(child: Image.file(File(p.join(photosDir.path, item.photo)))),
            ),
          ),
          SafeArea(
            top: false,
            child: Wrap(
              alignment: WrapAlignment.center,
              children: [
                if (!isMain)
                  TextButton.icon(
                    onPressed: () async {
                      await db.setMainPhoto(productId, item.photo);
                      navigator.pop();
                    },
                    icon: const Icon(Icons.star_outline),
                    label: Text(tr('اجعلها الأساسية', 'Make it the main photo')),
                  ),
                TextButton.icon(
                  onPressed: () async {
                    final store = await _pickStore(context);
                    if (store == null) return;
                    await db.putGalleryPhoto(productId, item.photo, storeId: store.id);
                    navigator.pop();
                  },
                  icon: const Icon(Icons.storefront),
                  label: Text(tr('المتجر', 'Store')),
                ),
                TextButton.icon(
                  onPressed: () => _edit(navigator),
                  icon: const Icon(Icons.crop),
                  label: Text(tr('قص', 'Crop')),
                ),
                TextButton.icon(
                  onPressed: () => _delete(context, navigator),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(tr('حذف', 'Delete')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
