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
  String _pesanStatus = "";
  String? _sentimenHasil; // "Positif" atau "Negatif"
  double? _skorAkurasi; // Persentase 0.0 - 100.0
  Color _warnaSentimen = Colors.grey;
  bool _isLoading = false;

  // Fungsi cerdas untuk menentukan URL Backend FastAPI secara otomatis
  Uri _getApiUrl() {
    if (kIsWeb) {
      return Uri.parse('http://127.0.0.1:8000/predict');
    } else {
      try {
        if (Platform.isAndroid) {
          // Ganti dengan IP WiFi/Hotspot laptopmu jika menggunakan HP Android fisik
          return Uri.parse('http://10.0.2.2:8000/predict');
        }
      } catch (_) {}
    }
    return Uri.parse('http://127.0.0.1:8000/predict');
  }

  // Parsing nilai akurasi/confidence secara aman (mendukung 0.0-1.0 maupun 0-100)
  double? _extractConfidence(Map<String, dynamic> data) {
    final dynamic raw = data['confidence'] ??
        data['akurasi'] ??
        data['probability'] ??
        data['score'];
    if (raw == null) return null;

    double? parsed;
    if (raw is num) {
      parsed = raw.toDouble();
    } else if (raw is String) {
      final cleaned = raw.replaceAll('%', '').trim();
      parsed = double.tryParse(cleaned);
    }

    if (parsed == null) return null;
    if (parsed >= 0.0 && parsed <= 1.0) {
      parsed = parsed * 100.0;
    }
    return parsed.clamp(0.0, 100.0);
  }

  // Hitung jumlah bintang (1-5) berdasarkan sentimen & skor akurasi
  int _hitungRatingBintang(String sentimen, double? akurasi) {
    final bool isPositif = sentimen.toLowerCase() == 'positif';
    final double score = akurasi ?? 85.0;

    if (isPositif) {
      return score >= 80.0 ? 5 : 4;
    } else {
      return score >= 80.0 ? 1 : 2;
    }
  }

  // Fungsi untuk mengirim ulasan ke Backend FastAPI
  Future<void> _analisisKeServer() async {
    String teksUlasan = _controller.text.trim();

    if (teksUlasan.isEmpty) {
      setState(() {
        _sentimenHasil = null;
        _skorAkurasi = null;
        _pesanStatus = "Silakan masukkan teks ulasan FTL Gym terlebih dahulu!";
        _warnaSentimen = Colors.orange.shade800;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _sentimenHasil = null;
      _skorAkurasi = null;
      _pesanStatus = "Menghubungkan ke Server FastAPI...";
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
        final Map<String, dynamic> data = jsonDecode(response.body);
        final String sentimen = (data['sentimen'] ?? '').toString();
        final double? akurasi = _extractConfidence(data);
        final bool isPositif = sentimen.toLowerCase() == 'positif';

        setState(() {
          _sentimenHasil = sentimen;
          _skorAkurasi = akurasi;
          _pesanStatus = "";
          _warnaSentimen = isPositif ? Colors.green.shade700 : Colors.red.shade700;
        });
      } else {
        setState(() {
          _sentimenHasil = null;
          _skorAkurasi = null;
          _pesanStatus =
              "Gagal mendapatkan respons dari server (Error code: ${response.statusCode}).";
          _warnaSentimen = Colors.red;
        });
      }
    } catch (e) {
      setState(() {
        _sentimenHasil = null;
        _skorAkurasi = null;
        _pesanStatus =
            "Terjadi kesalahan koneksi ke server:\nPastikan FastAPI di laptop sudah menyala!";
        _warnaSentimen = Colors.red;
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Widget _buildResultCard() {
    if (_sentimenHasil == null || _sentimenHasil!.isEmpty) {
      return Card(
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              const Text(
                'Status Sistem:',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 10),
              Text(
                _pesanStatus,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _warnaSentimen,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final bool isPositif = _sentimenHasil!.toLowerCase() == 'positif';
    final int jumlahBintang = _hitungRatingBintang(_sentimenHasil!, _skorAkurasi);
    final Color bgCard = isPositif ? Colors.green.shade50 : Colors.red.shade50;

    return Card(
      elevation: 4,
      color: bgCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: _warnaSentimen.withOpacity(0.45), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const Text(
              'Hasil Klasifikasi Naive Bayes:',
              style: TextStyle(fontSize: 14, color: Colors.black54),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: _warnaSentimen,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _sentimenHasil!.toUpperCase(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 1.0,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Rating Bintang Otomatis
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return Icon(
                  index < jumlahBintang
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: Colors.amber.shade600,
                  size: 36,
                );
              }),
            ),
            const SizedBox(height: 4),
            Text(
              'Rating Bintang: $jumlahBintang / 5',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),

            const Divider(height: 24),

            // Skor Akurasi / Confidence
            if (_skorAkurasi != null) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Skor Akurasi Prediksi:',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  Text(
                    '${_skorAkurasi!.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _warnaSentimen,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (_skorAkurasi! / 100.0).clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: Colors.grey.shade300,
                  valueColor: AlwaysStoppedAnimation<Color>(_warnaSentimen),
                ),
              ),
            ] else ...[
              const Text(
                'Skor Akurasi: Belum dikirim dari endpoint /predict',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool adaHasil = _sentimenHasil != null || _pesanStatus.isNotEmpty;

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
                        hintText:
                            'Contoh: Alatnya sangat lengkap, tempat bersih dan nyaman...',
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
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2),
                              )
                            : const Icon(Icons.analytics),
                        label: Text(
                          _isLoading ? 'Menganalisis...' : 'Analisis',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
            if (adaHasil) _buildResultCard(),
          ],
        ),
      ),
    );
  }
}