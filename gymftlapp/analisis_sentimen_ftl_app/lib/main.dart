import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show Platform;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Analisis Sentimen FTL Gym Bekasi',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue.shade800),
        useMaterial3: true,
      ),
      home: const SentimentScreen(),
    );
  }
}

class SentimentScreen extends StatefulWidget {
  const SentimentScreen({super.key});

  @override
  _SentimentScreenState createState() => _SentimentScreenState();
}

class _SentimentScreenState extends State<SentimentScreen> {
  final TextEditingController _controller = TextEditingController();
  String _hasilSentimen = "";
  Color _warnaSentimen = Colors.grey;
  bool _isLoading = false;

  // Fungsi cerdas untuk menentukan URL Backend FastAPI secara otomatis
  Uri _getApiUrl() {
    if (kIsWeb) {
      // Jika diakses melalui Google Chrome (Web)
      return Uri.parse('http://127.0.0.1:8000/predict');
    } else {
      try {
        if (Platform.isAndroid) {
          // CATATAN: Jika kamu nanti pakai HP Android fisik, ganti IP di bawah 
          // dengan IP WiFi/Hotspot laptopmu (cek via 'ipconfig'). 
          // Jika pakai Emulator Android Studio, biarkan '10.0.2.2'.
          return Uri.parse('http://10.0.2.2:8000/predict');
        }
      } catch (_) {
        // Fallback default untuk platform lain
      }
    }
    return Uri.parse('http://127.0.0.1:8000/predict');
  }

  // Fungsi untuk mengirim ulasan ke Backend FastAPI
  Future<void> _analisisKeServer() async {
    String teksUlasan = _controller.text.trim();

    if (teksUlasan.isEmpty) {
      setState(() {
        _hasilSentimen = "Silakan masukkan teks ulasan FTL Gym terlebih dahulu!";
        _warnaSentimen = Colors.orange.shade800;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _hasilSentimen = "Menghubungkan ke Server FastAPI...";
      _warnaSentimen = Colors.blue.shade700;
    });

    final Uri url = _getApiUrl();

    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"komentar": teksUlasan}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        String sentimen = data['sentimen'];

        setState(() {
          _hasilSentimen = "Hasil Klasifikasi Naive Bayes: $sentimen";
          _warnaSentimen = (sentimen.toLowerCase() == 'positif') ? Colors.green.shade700 : Colors.red.shade700;
        });
      } else {
        setState(() {
          _hasilSentimen = "Gagal mendapatkan respons dari server (Error code: ${response.statusCode}).";
          _warnaSentimen = Colors.red;
        });
      }
    } catch (e) {
      setState(() {
        _hasilSentimen = "Terjadi kesalahan koneksi ke server:\nPastikan FastAPI di laptop sudah menyala!";
        _warnaSentimen = Colors.red;
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Analisis Sentimen FTL Gym',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.blue.shade800,
        elevation: 2,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Masukkan Ulasan Pengguna FTL Gym:',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _controller,
                      maxLines: 5,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        hintText: 'Contoh: Alatnya sangat lengkap, tempat bersih dan nyaman...',
                        filled: true,
                        fillColor: Colors.grey.shade50,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isLoading ? null : _analisisKeServer,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade800,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Icon(Icons.analytics),
                        label: Text(
                          _isLoading ? 'Menganalisis...' : 'Analisis',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
            if (_hasilSentimen.isNotEmpty)
              Card(
                elevation: 3,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      const Text(
                        'Hasil Prediksi Sistem:',
                        style: TextStyle(fontSize: 14, color: Colors.grey),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _hasilSentimen,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: _warnaSentimen,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}