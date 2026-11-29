import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:crop_your_image/crop_your_image.dart';
import 'package:image/image.dart' as img; // Pustaka untuk memutar gambar

class DialogSesuaikanFoto extends StatefulWidget {
  final Uint8List imageBytes;
  final double aspectRatio;

  const DialogSesuaikanFoto({
    super.key,
    required this.imageBytes,
    this.aspectRatio = 245 / 125, // Rasio pas dengan kotak PDF
  });

  @override
  State<DialogSesuaikanFoto> createState() => _DialogSesuaikanFotoState();
}

class _DialogSesuaikanFotoState extends State<DialogSesuaikanFoto> {
  final _cropController = CropController();
  late Uint8List _currentImageBytes; // Menyimpan gambar yang aktif (bisa berubah saat diputar)
  int _rotationCount = 0; // Penanda berapa kali gambar diputar
  bool _isCropping = false;
  bool _isRotating = false;

  @override
  void initState() {
    super.initState();
    _currentImageBytes = widget.imageBytes; // Isi awal diambil dari foto yang dipilih
  }

  // Fungsi untuk memutar gambar 90 derajat searah jarum jam
  Future<void> _putarFoto() async {
    if (_isRotating || _isCropping) return;
    setState(() => _isRotating = true);

    try {
      // 1. Baca data gambar mentah
      final decoded = img.decodeImage(_currentImageBytes);
      if (decoded != null) {
        // 2. Putar 90 derajat
        final rotated = img.copyRotate(decoded, angle: 90);
        // 3. Ubah kembali menjadi format JPG agar ringan
        final rotatedBytes = Uint8List.fromList(img.encodeJpg(rotated, quality: 90));

        if (!mounted) return;
        setState(() {
          _currentImageBytes = rotatedBytes;
          _rotationCount++; // Ubah key agar bingkai crop menyesuaikan bentuk baru
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isRotating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Sesuaikan Posisi Foto'),
        actions: [
          if (_isCropping)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Color(0xFF23d5ab),
                  strokeWidth: 2,
                ),
              ),
            )
          else
            TextButton(
              onPressed: () {
                setState(() => _isCropping = true);
                _cropController.crop();
              },
              child: const Text(
                'SIMPAN',
                style: TextStyle(
                  color: Color(0xFF23d5ab),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Cubit untuk memperbesar, geser untuk menyesuaikan frame',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          Expanded(
            child: _isRotating
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF23d5ab)),
                  )
                : Crop(
                    key: ValueKey(_rotationCount), // Memaksa widget Crop memuat ulang bentuk baru
                    image: _currentImageBytes,
                    controller: _cropController,
                    aspectRatio: widget.aspectRatio,
                    interactive: true,
                    fixCropRect: true,
                    baseColor: Colors.black,
                    maskColor: Colors.black.withValues(alpha: 0.7),
                    cornerDotBuilder: (size, edgeAlignment) => const SizedBox.shrink(),
                    onCropped: (result) {
                      if (!mounted) return;
                      if (result is CropSuccess) {
                        Navigator.pop(context, result.croppedImage);
                      } else {
                        setState(() => _isCropping = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Gagal memotong foto, silakan coba lagi.'),
                          ),
                        );
                      }
                    },
                  ),
          ),
          // Tombol Putar Foto di bagian bawah layar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: OutlinedButton.icon(
                onPressed: _isRotating || _isCropping ? null : _putarFoto,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF23d5ab),
                  side: const BorderSide(color: Color(0xFF23d5ab)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                icon: const Icon(Icons.rotate_right),
                label: const Text('Putar Foto 90°'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
