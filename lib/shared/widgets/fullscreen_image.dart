import 'package:flutter/material.dart';

import '../../app/typography.dart';

class ImagePreview extends StatelessWidget {
  const ImagePreview({
    super.key,
    required this.sourceUrl,
    required this.child,
    this.fallbackAsset,
    this.sourceUrls = const [],
    this.initialIndex = 0,
  });

  final String sourceUrl;
  final String? fallbackAsset;
  final List<String> sourceUrls;
  final int initialIndex;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: sourceUrl.isEmpty && sourceUrls.isEmpty && fallbackAsset == null
          ? null
          : () => Navigator.of(context, rootNavigator: true).push<void>(
              MaterialPageRoute(
                builder: (_) => _FullscreenImage(
                  urls: sourceUrls.isEmpty ? [sourceUrl] : sourceUrls,
                  initialIndex: initialIndex,
                  fallbackAsset: fallbackAsset,
                ),
                fullscreenDialog: true,
              ),
            ),
      child: child,
    );
  }
}

class _FullscreenImage extends StatefulWidget {
  const _FullscreenImage({
    required this.urls,
    required this.initialIndex,
    this.fallbackAsset,
  });

  final List<String> urls;
  final int initialIndex;
  final String? fallbackAsset;

  @override
  State<_FullscreenImage> createState() => _FullscreenImageState();
}

class _FullscreenImageState extends State<_FullscreenImage> {
  late int _index = widget.initialIndex.clamp(0, widget.urls.length - 1);
  late final _controller = PageController(initialPage: _index);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: PageView.builder(
                controller: _controller,
                itemCount: widget.urls.length,
                onPageChanged: (value) => setState(() => _index = value),
                itemBuilder: (context, index) => InteractiveViewer(
                  minScale: 1,
                  maxScale: 5,
                  child: Center(
                    child:
                        widget.urls[index].isEmpty &&
                            widget.fallbackAsset != null
                        ? Image.asset(
                            widget.fallbackAsset!,
                            fit: BoxFit.contain,
                          )
                        : Image.network(
                            widget.urls[index],
                            fit: BoxFit.contain,
                            loadingBuilder: (context, child, progress) =>
                                progress == null
                                ? child
                                : const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                            errorBuilder: (context, error, stackTrace) =>
                                widget.fallbackAsset != null
                                ? Image.asset(
                                    widget.fallbackAsset!,
                                    fit: BoxFit.contain,
                                  )
                                : Text(
                                    '原图加载失败，请返回后重试',
                                    style: PicpacTypography.body.copyWith(
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                  ),
                ),
              ),
            ),
            if (widget.urls.length > 1)
              Positioned(
                bottom: 24,
                left: 0,
                right: 0,
                child: Text(
                  '${_index + 1} / ${widget.urls.length}',
                  textAlign: TextAlign.center,
                  style: PicpacTypography.caption.copyWith(color: Colors.white),
                ),
              ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                tooltip: '关闭原图',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
