import 'package:material_ui/material_ui.dart';

/// Jarak tepi dialog yang dipakai bersama supaya semua form dialog punya
/// lebar tampilan yang sama di layar.
const EdgeInsets appDialogInsetPadding = EdgeInsets.symmetric(
  horizontal: 24,
  vertical: 24,
);

/// Padding isi dialog. Ikut diperhitungkan saat menghitung lebar konten
/// supaya dialog tidak menyempit di layar kecil.
const EdgeInsets appDialogContentPadding = EdgeInsets.fromLTRB(20, 12, 20, 0);

/// Tinggi maksimum area konten dialog. Bila isi form lebih tinggi dari ini,
/// kontennya bisa digulir (tidak terpotong).
const double appDialogContentMaxHeight = 420;

/// Lebar konten dialog yang stabil, tidak mengikuti panjang teks di dalamnya.
///
/// Tanpa batas ini `AlertDialog` menyusut/membesar mengikuti lebar intrinsik
/// konten, sehingga nominal "Rp 500.000" dan "Rp 132.000.000" menghasilkan
/// ukuran dialog yang jauh berbeda.
double appDialogContentWidth(BuildContext context) {
  final double screenWidth = MediaQuery.sizeOf(context).width;
  final double available = screenWidth -
      appDialogInsetPadding.horizontal -
      appDialogContentPadding.horizontal;
  return available.clamp(200.0, 400.0).toDouble();
}

/// Bungkus isi dialog dengan lebar konsisten dan area gulir vertikal.
class AppDialogContent extends StatelessWidget {
  final Widget child;
  final double? maxHeight;

  const AppDialogContent({
    super.key,
    required this.child,
    this.maxHeight,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: appDialogContentWidth(context),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: maxHeight ?? appDialogContentMaxHeight,
        ),
        child: SingleChildScrollView(child: child),
      ),
    );
  }
}
