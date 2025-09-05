import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'apotek.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  static const Color baseColor = Color(0xFFE3F2FD); // biru pastel
  static const Color accentMint = Color(0xFFB2DFDB); // mint
  static const Color accentCyan = Color(0xFF80DEEA); // cyan pastel

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Apotek',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: baseColor,
        textTheme: GoogleFonts.nunitoTextTheme(),
        colorScheme: ColorScheme.light(
          primary: Colors.cyan,
          secondary: accentMint,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: accentMint,
          foregroundColor: Colors.black87,
          centerTitle: true,
          elevation: 1,
        ),
        cardTheme: CardThemeData( // ✅ gunakan CardThemeData
          elevation: 3,
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)), // pakai all biar konsisten const
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: accentCyan,
            foregroundColor: Colors.black,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            textStyle: GoogleFonts.nunito(fontWeight: FontWeight.w700),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.black12),
          ),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  final String baseUrl = "http://127.0.0.1:8000";

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      appBar: AppBar(
        title: Text("Apotek App", style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: Icon(Icons.local_pharmacy, size: 26),
          )
        ],
      ),
      body: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: size.width * 0.12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.medication_liquid, size: 90, color: Colors.cyan.shade700),
              const SizedBox(height: 18),
              Text(
                "Manajemen Data Apotek",
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                "CRUD lengkap untuk pasien, kasir, distributor, obat, pembelian/penjualan, detail, & log stok.",
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(fontSize: 14, color: Colors.black54),
              ),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                icon: const Icon(Icons.inventory_2),
                label: const Text("Masuk ke Dashboard"),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ApotekPage(baseUrl: baseUrl)),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
