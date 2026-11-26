import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const FtlSentimentApp());
}

class FtlSentimentApp extends StatelessWidget {
  const FtlSentimentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FTL Gym Bekasi - Sentiment AI',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B0F19),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF38BDF8),
          secondary: Color(0xFF22D3EE),
          surface: Color(0xFF151C2C),
        ),
        useMaterial3: true,
      ),
      home: const SentimentScreen(),
    );
  }
}

class SentimentScreen extends StatefulWidget {
  const SentimentScreen({super.key});

  @override
  State<SentimentScreen> createState() => _SentimentScreenState();
}

class _SentimentScreenState extends State<SentimentScreen> {
  final TextEditingController _controller = TextEditingController();

  String _pesanStatus = "";
  String? _sentimenHasil;
  double? _skorAkurasi;
  bool _isLoading = false;

  static const _contohUlasan = [
    {
      'label': 'Alat & Tempat',
      'text':
          'Gymnya luas, alat lengkap banget, kamar mandi bersih dan air hangat lancar!',
    },
    {
      'label': 'Keluhan AC & Parkir',
      'text':
          'AC di lantai 2 kurang dingin dan area parkir sering penuh bikin susah keluar.',
    },
    {
      'label': 'Trainer Ramah',
      'text':
          'Staff dan PT ramah banget, suasana latihan nyaman dan worth it harganya.',
    },
  ];

  Uri _getApiUrl() {
    if (kIsWeb) {
      return Uri.parse('http://127.0.0.1:8000/predict');
    } else {
      try {
        if (Platform.isAndroid) {
          // Ganti angka IP ini dengan IPv4 Wi-Fi laptop kamu dari ipconfig
          return Uri.parse('http://192.168.1.3:8000/predict');
        }
      } catch (_) {}
    }
    return Uri.parse('http://127.0.0.1:8000/predict');
  }

  double? _extractConfidence(Map<String, dynamic> data) {
    final dynamic raw = data['akurasi'] ??
        data['confidence'] ??
        data['probability'] ??
        data['score'];
    if (raw == null) return null;

    double? parsed;
    if (raw is num) {
      parsed = raw.toDouble();
    } else if (raw is String) {
      parsed = double.tryParse(raw.replaceAll('%', '').trim());
    }

    if (parsed == null) return null;
    if (parsed >= 0.0 && parsed <= 1.0) {
      parsed = parsed * 100.0;
    }
    return parsed.clamp(0.0, 100.0);
  }

  int _hitungRatingBintang(String sentimen, double? akurasi) {
    final bool isPositif = sentimen.toLowerCase() == 'positif';
    final double score = akurasi ?? 85.0;
    if (isPositif) {
      return score >= 80.0 ? 5 : 4;
    } else {
      return score >= 80.0 ? 1 : 2;
    }
  }

  Future<void> _analisisKeServer() async {
    final String teksUlasan = _controller.text.trim();
    FocusScope.of(context).unfocus();

    if (teksUlasan.isEmpty) {
      setState(() {
        _sentimenHasil = null;
        _skorAkurasi = null;
        _pesanStatus = "Tulis atau pilih contoh ulasan FTL Gym dulu ya.";
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _sentimenHasil = null;
      _skorAkurasi = null;
      _pesanStatus = "";
    });

    try {
      final response = await http
          .post(
            _getApiUrl(),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({"komentar": teksUlasan}),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        final String sentimen = (data['sentimen'] ?? '').toString();
        final double? akurasi = _extractConfidence(data);

        setState(() {
          _sentimenHasil = sentimen;
          _skorAkurasi = akurasi;
          _pesanStatus = "";
        });
      } else {
        setState(() {
          _pesanStatus = "Server merespons error (${response.statusCode}).";
        });
      }
    } catch (_) {
      setState(() {
        _pesanStatus =
            "Gagal terhubung ke API FastAPI. Pastikan container Docker di port 8000 aktif.";
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _resetForm() {
    setState(() {
      _controller.clear();
      _sentimenHasil = null;
      _skorAkurasi = null;
      _pesanStatus = "";
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.0, -0.85),
            radius: 1.2,
            colors: [
              Color(0xFF16243E),
              Color(0xFF0B0F19),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 24),
                    _buildInputCard(),
                    const SizedBox(height: 20),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      switchInCurve: Curves.easeOutCubic,
                      child: _buildOutputSection(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF38BDF8), Color(0xFF6366F1)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF38BDF8).withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(
            Icons.fitness_center_rounded,
            color: Colors.white,
            size: 26,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'FTL GYM BEKASI',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF38BDF8).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFF38BDF8).withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Text(
                      '(3 CABANG DI BEKASI)',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF38BDF8),
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Analisis Sentimen Ulasan Pelanggan FTL Gym Bekasi',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade400,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInputCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF151C2C).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Tulis Ulasan Pelanggan',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              if (_controller.text.isNotEmpty)
                GestureDetector(
                  onTap: _resetForm,
                  child: Text(
                    'Reset',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade400,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(
              fontSize: 14.5,
              color: Colors.white,
              height: 1.45,
            ),
            decoration: InputDecoration(
              hintText:
                  'Contoh: Tempatnya nyaman, alat lengkap, dan kebersihan terjaga...',
              hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13.5),
              filled: true,
              fillColor: const Color(0xFF0D1320),
              contentPadding: const EdgeInsets.all(16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide:
                    const BorderSide(color: Color(0xFF38BDF8), width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Coba cepat:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _contohUlasan.map((item) {
              return InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  setState(() {
                    _controller.text = item['text']!;
                  });
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Text(
                    item['label']!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFCBD5E1),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF38BDF8), Color(0xFF6366F1)],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _isLoading ? null : _analisisKeServer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Analisis',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOutputSection() {
    if (_pesanStatus.isNotEmpty) {
      return Container(
        key: const ValueKey('status_box'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline_rounded, color: Color(0xFFFBBF24)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _pesanStatus,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFFFDE68A),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_sentimenHasil == null || _sentimenHasil!.isEmpty) {
      return const SizedBox.shrink(key: ValueKey('empty_box'));
    }

    final bool isPositif = _sentimenHasil!.toLowerCase() == 'positif';
    final int jumlahBintang =
        _hitungRatingBintang(_sentimenHasil!, _skorAkurasi);

    final Color accentColor =
        isPositif ? const Color(0xFF10B981) : const Color(0xFFF43F5E);
    final Color cardTint =
        isPositif ? const Color(0xFF064E3B) : const Color(0xFF4C0519);

    return Container(
      key: ValueKey('result_${_sentimenHasil}_$_skorAkurasi'),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            cardTint.withValues(alpha: 0.45),
            const Color(0xFF151C2C),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.55),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'HASIL PREDIKSI MODEL',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                  color: Colors.grey.shade400,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: accentColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isPositif
                          ? Icons.trending_up_rounded
                          : Icons.trending_down_rounded,
                      color: accentColor,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _sentimenHasil!.toUpperCase(),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final bool aktif = index < jumlahBintang;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Icon(
                        aktif ? Icons.star_rounded : Icons.star_outline_rounded,
                        color: aktif
                            ? const Color(0xFFFBBF24)
                            : Colors.grey.shade600,
                        size: 36,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 6),
                Text(
                  'Estimasi Rating: $jumlahBintang.0 / 5.0',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (_skorAkurasi != null) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Confidence Score',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade300,
                  ),
                ),
                Text(
                  '${_skorAkurasi!.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: (_skorAkurasi! / 100.0).clamp(0.0, 1.0),
                minHeight: 10,
                backgroundColor: Colors.white.withValues(alpha: 0.08),
                valueColor: AlwaysStoppedAnimation<Color>(accentColor),
              ),
            ),
          ],
        ],
      ),
    );
  }
}



