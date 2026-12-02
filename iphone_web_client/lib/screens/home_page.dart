import 'dart:convert';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/prediction_result.dart';
import '../models/vision_result.dart';
import '../services/iphone_api.dart';
import 'login_page.dart';

class HomePage extends StatefulWidget {
  final String username;
  final String namaLengkap;
  final String? fotoProfil;

  const HomePage({
    super.key,
    this.username = 'admin',
    this.namaLengkap = 'Administrator',
    this.fotoProfil,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Index menu Navigasi:
  // 0 = Prediksi Harga
  // 1 = Dataset
  // 2 = Tentang Kami
  int selectedMenuIndex = 0;
  bool isSidebarExpanded = true;

  // Data Profil Pengguna Aktif
  late String currentUsername;
  late String currentNamaLengkap;
  String? currentFotoProfilBase64;
  Uint8List? currentFotoProfilBytes;

  // 1. Pemetaan Seri ke Model sesuai Database Excel
  final seriToModels = {
    'Seri 11': ['iPhone 11', 'iPhone 11 Pro', 'iPhone 11 Pro Max'],
    'Seri 12': ['iPhone 12 mini', 'iPhone 12', 'iPhone 12 Pro', 'iPhone 12 Pro Max'],
    'Seri 13': ['iPhone 13 mini', 'iPhone 13', 'iPhone 13 Pro', 'iPhone 13 Pro Max'],
    'Seri 14': ['iPhone 14', 'iPhone 14 Plus', 'iPhone 14 Pro', 'iPhone 14 Pro Max'],
    'Seri 15': ['iPhone 15', 'iPhone 15 Plus', 'iPhone 15 Pro', 'iPhone 15 Pro Max'],
    'Seri 16': ['iPhone 16', 'iPhone 16 Plus', 'iPhone 16 Pro', 'iPhone 16 Pro Max'],
    'Seri 17': ['iPhone 17', 'iPhone 17 Pro', 'iPhone 17 Pro Max'],
  };

  // 2. Pemetaan Model ke Pilihan Storage (Min s/d Max) sesuai Database Excel
  final modelToStorages = {
    'iPhone 11': ['64 GB', '128 GB', '256 GB'],
    'iPhone 11 Pro': ['64 GB', '256 GB', '512 GB'],
    'iPhone 11 Pro Max': ['64 GB', '256 GB', '512 GB'],
    'iPhone 12 mini': ['64 GB', '128 GB', '256 GB'],
    'iPhone 12': ['64 GB', '128 GB', '256 GB'],
    'iPhone 12 Pro': ['128 GB', '256 GB', '512 GB'],
    'iPhone 12 Pro Max': ['128 GB', '256 GB', '512 GB'],
    'iPhone 13 mini': ['128 GB', '256 GB', '512 GB'],
    'iPhone 13': ['128 GB', '256 GB', '512 GB'],
    'iPhone 13 Pro': ['128 GB', '256 GB', '512 GB', '1 TB'],
    'iPhone 13 Pro Max': ['128 GB', '256 GB', '512 GB', '1 TB'],
    'iPhone 14': ['128 GB', '256 GB', '512 GB'],
    'iPhone 14 Plus': ['128 GB', '256 GB', '512 GB'],
    'iPhone 14 Pro': ['128 GB', '256 GB', '512 GB', '1 TB'],
    'iPhone 14 Pro Max': ['128 GB', '256 GB', '512 GB', '1 TB'],
    'iPhone 15': ['128 GB', '256 GB', '512 GB'],
    'iPhone 15 Plus': ['128 GB', '256 GB', '512 GB'],
    'iPhone 15 Pro': ['128 GB', '256 GB', '512 GB', '1 TB'],
    'iPhone 15 Pro Max': ['256 GB', '512 GB', '1 TB'],
    'iPhone 16': ['128 GB', '256 GB', '512 GB'],
    'iPhone 16 Plus': ['128 GB', '256 GB', '512 GB'],
    'iPhone 16 Pro': ['128 GB', '256 GB', '512 GB', '1 TB'],
    'iPhone 16 Pro Max': ['256 GB', '512 GB', '1 TB'],
    'iPhone 17': ['256 GB', '512 GB'],
    'iPhone 17 Pro': ['256 GB', '512 GB', '1 TB'],
    'iPhone 17 Pro Max': ['256 GB', '512 GB', '1 TB', '2 TB'],
  };

  // 3. Rentang Referensi Battery Health (%) per Seri
  final seriToBhRange = {
    'Seri 11': [70, 88],
    'Seri 12': [72, 90],
    'Seri 13': [76, 93],
    'Seri 14': [80, 95],
    'Seri 15': [84, 98],
    'Seri 16': [88, 100],
    'Seri 17': [92, 100],
  };

  final kondisiList = ['Seperti Baru', 'Bagus', 'Cukup Bagus', 'Lecet'];
  final kelengkapanList = ['Fullset', 'Unit Only'];
  // 0 = 0/Habis, 1..12 = 1 Bulan s/d 12 Bulan
  final bulanGaransiList = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];

  final List<String> sideLabels = const [
    'Depan',
    'Belakang',
    'Atas',
    'Bawah',
    'Kanan',
    'Kiri',
  ];

  final storeLinks = [
    {
      'title': 'SALURAN GETLY - WHATSAPP CHANNEL',
      'url': 'https://whatsapp.com/channel/0029Vb6W929KQuJScubkNw16',
      'image': 'assets/images/wa.jpg',
    },
    {
      'title': 'WHATSAPP UNTUK BELI HP di GETLY',
      'url': 'http://wa.me/628131656644',
      'image': 'assets/images/wa.jpg',
    },
    {
      'title': 'WHATSAPP UNTUK JUAL HP di GETLY',
      'url': 'http://wa.me/6281367771217',
      'image': 'assets/images/wa.jpg',
    },
    {
      'title': 'KATALOG GETLY',
      'url': 'https://www.instagram.com/getly.catalog',
      'image': 'assets/images/getly.png',
    },
    {
      'title': 'INSTAGRAM',
      'url': 'https://www.instagram.com/getly.id',
      'image': 'assets/images/ig.jpg',
    },
    {
      'title': 'WHATSAPP CUSTOMER SERVICE',
      'url': 'https://wa.me/6285181302488',
      'image': 'assets/images/wa.jpg',
    },
  ];

  String selectedSeri = 'Seri 11';
  String selectedModel = 'iPhone 11';
  String datasetFilterModel = 'iPhone 11';
  String selectedStorage = '64 GB';
  String selectedKondisi = 'Bagus';
  String selectedKelengkapan = 'Fullset';
  String selectedGaransi = 'Ex Internasional';
  int selectedSisaGaransi = 0;
  final TextEditingController bhController = TextEditingController(text: '80');

  bool loading = false;
  String? error;
  PredictionResult? result;
  List historyList = [];
  List datasetList = [];

  // State 6 Foto Kondisi Fisik (Minimal 6 & Maksimal 6)
  final ImagePicker _picker = ImagePicker();
  final List<Uint8List?> sideImages = List<Uint8List?>.filled(6, null);
  final List<String?> sideFilenames = List<String?>.filled(6, null);
  bool detectingImage = false;
  String? visionError;
  VisionResult? visionResult;

  // State Screenshot Battery Health (Opsional)
  Uint8List? bhScreenshotBytes;
  String? bhScreenshotName;
  bool detectingBh = false;
  String? bhVisionError;
  BatteryHealthVisionResult? bhVisionResult;

  // State Screenshot Mengenai / Tipe HP (Opsional)
  Uint8List? aboutScreenshotBytes;
  String? aboutScreenshotName;
  bool detectingAbout = false;
  String? aboutVisionError;
  DeviceInfoVisionResult? aboutVisionResult;

  int get uploadedPhotoCount => sideImages.where((img) => img != null).length;

  bool get isKondisiLocked => uploadedPhotoCount > 0 || visionResult != null;
  bool get isBatteryHealthLocked => bhScreenshotBytes != null;
  bool get isDeviceInfoLocked => aboutScreenshotBytes != null;
  bool get isAnyVisionBusy => detectingImage || detectingBh || detectingAbout;

  List<String> getAvailableGaransi() {
    return [
      'Ex Internasional',
      'Resmi Indonesia',
    ];
  }

  @override
  void initState() {
    super.initState();
    currentUsername = widget.username;
    currentNamaLengkap = widget.namaLengkap;
    currentFotoProfilBase64 = widget.fotoProfil;
    currentFotoProfilBytes = _decodeBase64Safe(widget.fotoProfil);
    loadData();
  }

  Uint8List? _decodeBase64Safe(String? b64) {
    if (b64 == null || b64.trim().isEmpty) return null;
    try {
      return base64Decode(b64);
    } catch (_) {
      return null;
    }
  }

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  Future loadData() async {
    try {
      final hist = await IphoneApi.getHistory();
      final ds = await IphoneApi.getDataset(model: datasetFilterModel);
      if (mounted) {
        setState(() {
          historyList = hist;
          datasetList = ds;
        });
      }
    } catch (_) {}
  }

  Future bukaLink(String urlString) async {
    final Uri uri = Uri.parse(urlString);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tidak dapat membuka link: $urlString')),
        );
      }
    }
  }

  String formatRupiah(double nilai) {
    String angka = nilai.toInt().toString();
    String hasil = '';
    int hitung = 0;
    for (int i = angka.length - 1; i >= 0; i--) {
      hitung++;
      hasil = angka[i] + hasil;
      if (hitung == 3 && i != 0) {
        hasil = '.$hasil';
        hitung = 0;
      }
    }
    return 'Rp $hasil';
  }

  void syncStorageAndWarranty() {
    final validModels = seriToModels[selectedSeri]!;
    if (!validModels.contains(selectedModel)) {
      selectedModel = validModels.first;
    }

    final validStorages = modelToStorages[selectedModel]!;
    if (!validStorages.contains(selectedStorage)) {
      selectedStorage = validStorages.first;
    }

    final validGaransi = getAvailableGaransi();
    if (!validGaransi.contains(selectedGaransi)) {
      selectedGaransi = validGaransi.first;
      selectedSisaGaransi = 0;
    }
  }

  // ===========================================================================
  // DIALOG EDIT PROFIL & KONFIRMASI LOG OUT
  // ===========================================================================
  Future<void> _showEditProfileDialog() async {
    final namaCtrl = TextEditingController(text: currentNamaLengkap);
    final passCtrl = TextEditingController();
    Uint8List? tempPhotoBytes = currentFotoProfilBytes;
    String? tempPhotoBase64 = currentFotoProfilBase64;
    bool photoRemoved = false;
    bool saving = false;
    bool obscurePass = true;
    String? dialogError;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final bool isDialogMobile = MediaQuery.of(ctx).size.width < 600;
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              insetPadding: EdgeInsets.symmetric(
                horizontal: isDialogMobile ? 16 : 40,
                vertical: 24,
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Edit Profil',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    onPressed: saving ? null : () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
              content: SizedBox(
                width: isDialogMobile ? double.maxFinite : 400,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 44,
                              backgroundColor: const Color(0xFF1E429F),
                              backgroundImage:
                                  tempPhotoBytes != null ? MemoryImage(tempPhotoBytes!) : null,
                              child: tempPhotoBytes == null
                                  ? Text(
                                      _getInitials(namaCtrl.text),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 26,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              alignment: WrapAlignment.center,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: saving
                                      ? null
                                      : () async {
                                          try {
                                            final XFile? picked = await _picker.pickImage(
                                              source: ImageSource.gallery,
                                              maxWidth: 400,
                                              imageQuality: 75,
                                            );
                                            if (picked == null) return;
                                            final bytes = await picked.readAsBytes();
                                            setDialogState(() {
                                              tempPhotoBytes = bytes;
                                              tempPhotoBase64 = base64Encode(bytes);
                                              photoRemoved = false;
                                              dialogError = null;
                                            });
                                          } catch (e) {
                                            setDialogState(() {
                                              dialogError = 'Gagal memilih foto: $e';
                                            });
                                          }
                                        },
                                  icon: const Icon(Icons.photo_camera_outlined, size: 16),
                                  label: const Text('Ganti Foto'),
                                ),
                                if (tempPhotoBytes != null)
                                  TextButton.icon(
                                    onPressed: saving
                                        ? null
                                        : () {
                                            setDialogState(() {
                                              tempPhotoBytes = null;
                                              tempPhotoBase64 = '';
                                              photoRemoved = true;
                                            });
                                          },
                                    icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                                    label: const Text('Hapus', style: TextStyle(color: Colors.red)),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      if (dialogError != null) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.red.shade200),
                          ),
                          child: Text(
                            dialogError!,
                            style: TextStyle(color: Colors.red.shade800, fontSize: 12.5),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      TextFormField(
                        initialValue: currentUsername,
                        enabled: false,
                        decoration: const InputDecoration(
                          labelText: 'Username',
                          prefixIcon: Icon(Icons.alternate_email, size: 18),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),

                      TextField(
                        controller: namaCtrl,
                        onChanged: (_) => setDialogState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Nama Lengkap',
                          prefixIcon: Icon(Icons.badge_outlined, size: 18),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),

                      TextField(
                        controller: passCtrl,
                        obscureText: obscurePass,
                        decoration: InputDecoration(
                          labelText: 'Password Baru (Opsional)',
                          hintText: 'Kosongkan jika tidak ingin mengganti',
                          prefixIcon: const Icon(Icons.lock_outline, size: 18),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            onPressed: () => setDialogState(() => obscurePass = !obscurePass),
                            icon: Icon(
                              obscurePass ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.of(ctx).pop(),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final newName = namaCtrl.text.trim();
                          final newPass = passCtrl.text.trim();
                          if (newName.length < 2) {
                            setDialogState(() => dialogError = 'Nama lengkap minimal 2 karakter.');
                            return;
                          }
                          if (newPass.isNotEmpty && newPass.length < 4) {
                            setDialogState(() => dialogError = 'Password baru minimal 4 karakter.');
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                            dialogError = null;
                          });

                          try {
                            final updated = await IphoneApi.updateProfile(
                              username: currentUsername,
                              namaLengkap: newName,
                              newPassword: newPass.isEmpty ? null : newPass,
                              fotoProfil: photoRemoved ? '' : tempPhotoBase64,
                            );

                            if (!mounted) return;
                            setState(() {
                              currentNamaLengkap = updated.namaLengkap;
                              currentFotoProfilBase64 = updated.fotoProfil;
                              currentFotoProfilBytes = _decodeBase64Safe(updated.fotoProfil);
                            });

                            if (ctx.mounted) Navigator.of(ctx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text('Profil berhasil diperbarui dan tersimpan di database!'),
                                backgroundColor: Colors.green.shade700,
                              ),
                            );
                          } catch (e) {
                            setDialogState(() {
                              saving = false;
                              dialogError = e.toString().replaceFirst('Exception: ', '');
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E429F),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                  child: saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Simpan Perubahan'),
                ),
              ],
            );
          },
        );
      },
    );

    namaCtrl.dispose();
    passCtrl.dispose();
  }

  Future<void> _confirmLogout() async {
    final bool? shouldLogout = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Konfirmasi Log Out', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Apakah Anda yakin ingin keluar dari akun @$currentUsername?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC81E1E),
              foregroundColor: Colors.white,
            ),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (shouldLogout == true && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    }
  }

  // ===========================================================================
  // 1. FUNGSI AMBIL GAMBAR KONDISI FISIK 6 SISI
  // ===========================================================================
  Future<void> pilihSatuFotoSlot(int index) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        imageQuality: 85,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      setState(() {
        sideImages[index] = bytes;
        sideFilenames[index] = file.name.isNotEmpty
            ? file.name
            : 'sisi_${sideLabels[index].toLowerCase()}.jpg';
        visionResult = null;
        visionError = null;
      });

      if (uploadedPhotoCount == 6) {
        await deteksiKondisiFisik6Sisi();
      }
    } catch (e) {
      setState(() => visionError = 'Gagal memuat foto sisi ${sideLabels[index]}: $e');
    }
  }

  Future<void> bukaKameraDenganGarisArahan({int startIndex = 0}) async {
    final List<Uint8List?>? updatedPhotos = await showDialog<List<Uint8List?>>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _WebcamSixSidesDialog(
        sideLabels: sideLabels,
        initialPhotos: List<Uint8List?>.from(sideImages),
        initialIndex: startIndex,
      ),
    );

    if (updatedPhotos != null) {
      setState(() {
        for (int i = 0; i < 6; i++) {
          sideImages[i] = updatedPhotos[i];
          if (updatedPhotos[i] != null && sideFilenames[i] == null) {
            sideFilenames[i] = 'kamera_${sideLabels[i].toLowerCase()}.jpg';
          }
        }
        visionResult = null;
        visionError = null;
      });

      if (uploadedPhotoCount == 6) {
        await deteksiKondisiFisik6Sisi();
      } else if (uploadedPhotoCount > 0) {
        setState(() {
          visionError =
              'Foto belum lengkap ($uploadedPhotoCount/6). Lengkapi 6 foto untuk analisa otomatis, atau hapus semua foto untuk mengisi manual.';
        });
      }
    }
  }

  Future<void> deteksiKondisiFisik6Sisi() async {
    if (uploadedPhotoCount != 6) {
      setState(() {
        visionError =
            'Wajib melengkapi tepat 6 foto (Depan, Belakang, Atas, Bawah, Kanan, Kiri). Saat ini terisi $uploadedPhotoCount/6 foto.';
      });
      return;
    }

    setState(() {
      detectingImage = true;
      visionError = null;
    });

    try {
      final List<Uint8List> bytesList = sideImages.map((e) => e!).toList();
      final List<String> namesList = List.generate(
        6,
        (i) => sideFilenames[i] ?? 'sisi_${sideLabels[i].toLowerCase()}.jpg',
      );

      final res = await IphoneApi.detectConditionSixSides(
        imageBytesList: bytesList,
        filenames: namesList,
      );

      setState(() {
        visionResult = res;
        if (kondisiList.contains(res.kondisiFisik)) {
          selectedKondisi = res.kondisiFisik;
        }
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '6 Sisi selesai dianalisis! Kondisi Fisik: ${res.kondisiFisik} (Terkunci otomatis)',
            ),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        visionError =
            'Gagal mendeteksi gambar ($msg). Pastikan server FastAPI di port 8000 aktif.';
      });
    } finally {
      if (mounted) {
        setState(() => detectingImage = false);
      }
    }
  }

  // ===========================================================================
  // 2. FUNGSI UPLOAD SCREENSHOT BATTERY HEALTH (OPSIONAL)
  // ===========================================================================
  Future<void> uploadScreenshotBatteryHealth() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 90,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      setState(() {
        bhScreenshotBytes = bytes;
        bhScreenshotName = file.name.isNotEmpty ? file.name : 'screenshot_bh.jpg';
        bhVisionResult = null;
        bhVisionError = null;
      });

      await deteksiScreenshotBatteryHealth();
    } catch (e) {
      setState(() => bhVisionError = 'Gagal memilih screenshot Battery Health: $e');
    }
  }

  Future<void> deteksiScreenshotBatteryHealth() async {
    if (bhScreenshotBytes == null) return;

    setState(() {
      detectingBh = true;
      bhVisionError = null;
    });

    try {
      final res = await IphoneApi.detectBatteryHealth(
        imageBytes: bhScreenshotBytes!,
        filename: bhScreenshotName ?? 'screenshot_bh.jpg',
      );

      setState(() {
        bhVisionResult = res;
        if (res.batteryHealth != null) {
          bhController.text = res.batteryHealth.toString();
        } else {
          bhVisionError = res.catatan;
        }
      });

      if (mounted && res.batteryHealth != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Battery Health terdeteksi: ${res.batteryHealth}% (Kolom dikunci otomatis)',
            ),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        bhVisionError = 'Gagal membaca screenshot Battery Health ($msg).';
      });
    } finally {
      if (mounted) {
        setState(() => detectingBh = false);
      }
    }
  }

  // ===========================================================================
  // 3. FUNGSI UPLOAD SCREENSHOT MENGENAI / TIPE HP (OPSIONAL)
  // ===========================================================================
  Future<void> uploadScreenshotAbout() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 90,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      setState(() {
        aboutScreenshotBytes = bytes;
        aboutScreenshotName = file.name.isNotEmpty ? file.name : 'screenshot_mengenai.jpg';
        aboutVisionResult = null;
        aboutVisionError = null;
      });

      await deteksiScreenshotAbout();
    } catch (e) {
      setState(() => aboutVisionError = 'Gagal memilih screenshot Mengenai: $e');
    }
  }

  Future<void> deteksiScreenshotAbout() async {
    if (aboutScreenshotBytes == null) return;

    setState(() {
      detectingAbout = true;
      aboutVisionError = null;
    });

    try {
      final res = await IphoneApi.detectDeviceInfo(
        imageBytes: aboutScreenshotBytes!,
        filename: aboutScreenshotName ?? 'screenshot_mengenai.jpg',
      );

      setState(() {
        aboutVisionResult = res;
        if (res.seri != null &&
            res.model != null &&
            seriToModels.containsKey(res.seri) &&
            seriToModels[res.seri]!.contains(res.model)) {
          selectedSeri = res.seri!;
          selectedModel = res.model!;
          syncStorageAndWarranty();
        } else {
          aboutVisionError = res.catatan;
        }
      });

      if (mounted && res.model != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Tipe HP terdeteksi: ${res.seri} - ${res.model} (Seri & Model dikunci otomatis)',
            ),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        aboutVisionError = 'Gagal membaca screenshot Mengenai ($msg).';
      });
    } finally {
      if (mounted) {
        setState(() => detectingAbout = false);
      }
    }
  }

  // ===========================================================================
  // PREDIKSI HARGA XGBOOST
  // ===========================================================================
  Future analyze() async {
    if (uploadedPhotoCount > 0 && visionResult == null) {
      setState(() => error =
          'Anda sudah mengunggah $uploadedPhotoCount/6 foto fisik. Lengkapi 6 foto hingga analisis selesai, atau hapus foto untuk isi Kondisi Fisik secara manual.');
      return;
    }
    if (bhScreenshotBytes != null && bhVisionResult?.batteryHealth == null) {
      setState(() => error =
          'Screenshot Battery Health belum terbaca valid. Unggah ulang screenshot yang jelas atau hapus screenshot untuk mengisi manual.');
      return;
    }
    if (aboutScreenshotBytes != null && aboutVisionResult?.model == null) {
      setState(() => error =
          'Screenshot Mengenai/Tipe HP belum terbaca valid. Unggah ulang screenshot yang jelas atau hapus screenshot untuk mengisi manual.');
      return;
    }

    final bh = int.tryParse(bhController.text.trim());
    if (bh == null || bh < 50 || bh > 100) {
      setState(() => error = 'Battery Health (%) harus diisi angka antara 50 s/d 100.');
      return;
    }

    setState(() {
      loading = true;
      error = null;
    });

    try {
      String statusGaransiApi = 'Ex Internasional';
      int sisaBln = 0;

      if (selectedGaransi == 'Resmi Indonesia') {
        if (selectedSisaGaransi == 0) {
          statusGaransiApi = 'Resmi Indonesia (Habis)';
          sisaBln = 0;
        } else {
          statusGaransiApi = 'Resmi Indonesia (Aktif)';
          sisaBln = selectedSisaGaransi;
        }
      }

      final value = await IphoneApi.predict(
        model: selectedModel,
        seri: selectedSeri,
        storage: selectedStorage,
        batteryHealth: bh,
        kondisiFisik: selectedKondisi,
        kelengkapan: selectedKelengkapan,
        statusGaransi: statusGaransiApi,
        sisaGaransi: sisaBln,
      );

      setState(() => result = value);
      await loadData();
    } catch (e) {
      setState(() => error = 'Gagal menghubungi server API. Pastikan FastAPI sedang berjalan di port 8000.');
    } finally {
      setState(() => loading = false);
    }
  }

  // ===========================================================================
  // POPOVER PROFIL UNTUK MOBILE APP BAR (TOP RIGHT)
  // ===========================================================================
  Widget buildMobileProfileAction() {
    return PopupMenuButton<String>(
      tooltip: 'Menu Profil',
      offset: const Offset(0, 48),
      elevation: 8,
      color: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      onSelected: (value) {
        if (value == 'edit_profile') {
          _showEditProfileDialog();
        } else if (value == 'logout') {
          _confirmLogout();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                currentNamaLengkap,
                style: const TextStyle(
                  color: Color(0xFF0F172A),
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                ),
              ),
              Text(
                '@$currentUsername',
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 8),
        PopupMenuItem<String>(
          value: 'edit_profile',
          child: Row(
            children: [
              Icon(Icons.edit_outlined, size: 20, color: Colors.indigo.shade800),
              const SizedBox(width: 12),
              const Text(
                'Edit Profil',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 8),
        const PopupMenuItem<String>(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout_rounded, size: 20, color: Color(0xFFC81E1E)),
              SizedBox(width: 12),
              Text(
                'Log Out',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: Color(0xFFC81E1E),
                ),
              ),
            ],
          ),
        ),
      ],
      child: CircleAvatar(
        radius: 18,
        backgroundColor: const Color(0xFF1E429F),
        backgroundImage: currentFotoProfilBytes != null
            ? MemoryImage(currentFotoProfilBytes!)
            : null,
        child: currentFotoProfilBytes == null
            ? Text(
                _getInitials(currentNamaLengkap),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              )
            : null,
      ),
    );
  }

  // ===========================================================================
  // WIDGET FOTO PROFIL + POPOVER UNTUK DESKTOP SIDEBAR
  // ===========================================================================
  Widget buildProfilePopoverButton() {
    return PopupMenuButton<String>(
      tooltip: 'Menu Profil',
      offset: const Offset(0, -125),
      elevation: 8,
      color: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      onSelected: (value) {
        if (value == 'edit_profile') {
          _showEditProfileDialog();
        } else if (value == 'logout') {
          _confirmLogout();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: 'edit_profile',
          child: Row(
            children: [
              Icon(Icons.edit_outlined, size: 20, color: Colors.indigo.shade800),
              const SizedBox(width: 12),
              const Text(
                'Edit Profil',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 8),
        const PopupMenuItem<String>(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout_rounded, size: 20, color: Color(0xFFC81E1E)),
              SizedBox(width: 12),
              Text(
                'Log Out',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: Color(0xFFC81E1E),
                ),
              ),
            ],
          ),
        ),
      ],
      child: Container(
        width: isSidebarExpanded ? 196 : 56,
        height: 58,
        padding: EdgeInsets.symmetric(horizontal: isSidebarExpanded ? 10 : 0),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        ),
        child: Row(
          mainAxisAlignment:
              isSidebarExpanded ? MainAxisAlignment.start : MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: const Color(0xFF1E429F),
              backgroundImage: currentFotoProfilBytes != null
                  ? MemoryImage(currentFotoProfilBytes!)
                  : null,
              child: currentFotoProfilBytes == null
                  ? Text(
                      _getInitials(currentNamaLengkap),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    )
                  : null,
            ),
            if (isSidebarExpanded) ...[
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currentNamaLengkap,
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '@$currentUsername',
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11.5,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.unfold_more_rounded, color: Color(0xFF64748B), size: 18),
            ],
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // WIDGET SIDEBAR (KHUSUS DESKTOP / TABLET)
  // ===========================================================================
  Widget buildSidebar() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: isSidebarExpanded ? 230 : 88,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Colors.grey.shade200, width: 1.5)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 20),
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => setState(() => isSidebarExpanded = !isSidebarExpanded),
            child: Container(
              width: 58,
              height: 58,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Image.asset(
                'assets/images/getly.png',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(Icons.phone_iphone_rounded, color: Color(0xFF1E429F), size: 30);
                },
              ),
            ),
          ),
          const SizedBox(height: 20),
          Divider(color: Colors.grey.shade200, thickness: 1, height: 1),
          const SizedBox(height: 24),

          buildSidebarMenuItem(
            index: 0,
            icon: Icons.devices_other_rounded,
            label: 'Prediksi Harga',
          ),
          const SizedBox(height: 16),

          buildSidebarMenuItem(
            index: 1,
            icon: Icons.menu_book_rounded,
            label: 'Dataset',
          ),
          const SizedBox(height: 16),

          buildSidebarMenuItem(
            index: 2,
            icon: Icons.person_outline_rounded,
            label: 'Tentang Kami',
          ),

          const Spacer(),
          Divider(color: Colors.grey.shade200, thickness: 1, height: 1),
          const SizedBox(height: 14),

          buildProfilePopoverButton(),
          const SizedBox(height: 18),
        ],
      ),
    );
  }

  Widget buildSidebarMenuItem({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final bool isSelected = selectedMenuIndex == index;

    return Tooltip(
      message: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          setState(() => selectedMenuIndex = index);
          if (index == 1) {
            loadData();
          }
        },
        child: Container(
          padding: const EdgeInsets.all(6),
          margin: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFEBF2FF) : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF1E429F) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  color: isSelected ? Colors.white : const Color(0xFF64748B),
                  size: 24,
                ),
              ),
              if (isSidebarExpanded) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: isSelected ? const Color(0xFF1E429F) : const Color(0xFF475569),
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                      fontSize: 14,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget buildStoreButton({
    required String title,
    required String url,
    required String imagePath,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: const Color(0xFF3F70CA),
        elevation: 2,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => bukaLink(url),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withOpacity(0.45), width: 1.2),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(
                    imagePath,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const Icon(Icons.storefront, color: Color(0xFF0A41A9), size: 26);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.open_in_new_rounded, color: Colors.white70, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // PANEL 1: DETEKSI KONDISI FISIK 6 SISI (OPSIONAL, MENGUNCI KONDISI FISIK)
  // ===========================================================================
  Widget buildVisionScannerCard({required bool isMobile}) {
    final int count = uploadedPhotoCount;

    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.indigo.shade100, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.indigo.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.document_scanner_rounded, color: Colors.indigo.shade800, size: 22),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Deteksi Otomatis Kondisi Fisik iPhone (6 Sisi - Opsional)',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: count == 6 ? Colors.green.shade100 : Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$count / 6 Foto',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: count == 6 ? Colors.green.shade900 : Colors.orange.shade900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Arahan: Berikan foto depan, belakang, atas, bawah, kanan, kiri (Minimal & maksimal 6 foto). Jika mengunggah foto, kolom Kondisi Fisik terkunci otomatis.',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.indigo.shade900,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: detectingImage
                    ? null
                    : () {
                        final firstEmpty = sideImages.indexWhere((img) => img == null);
                        bukaKameraDenganGarisArahan(startIndex: firstEmpty == -1 ? 0 : firstEmpty);
                      },
                icon: const Icon(Icons.camera_alt_rounded, size: 18),
                label: const Text('Ambil dengan Kamera'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo.shade700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
              if (count == 6 && !detectingImage)
                ElevatedButton.icon(
                  onPressed: deteksiKondisiFisik6Sisi,
                  icon: const Icon(Icons.auto_awesome, size: 18),
                  label: const Text('Analisis Ulang 6 Foto'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade700,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              if (count > 0)
                TextButton.icon(
                  onPressed: detectingImage
                      ? null
                      : () {
                          setState(() {
                            for (int i = 0; i < 6; i++) {
                              sideImages[i] = null;
                              sideFilenames[i] = null;
                            }
                            visionResult = null;
                            visionError = null;
                          });
                        },
                  icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                  label: const Text(
                    'Hapus Semua Foto (Buka Isi Manual)',
                    style: TextStyle(color: Colors.red, fontSize: 12.5),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 14),

          LayoutBuilder(
            builder: (context, constraints) {
              // 2 kolom di HP sempit, 3 kolom di tablet, 6 kolom di layar lebar
              final int cols = constraints.maxWidth > 720
                  ? 6
                  : (constraints.maxWidth > 420 ? 3 : 2);
              final double itemWidth = (constraints.maxWidth - (10 * (cols - 1))) / cols;

              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: List.generate(6, (index) {
                  final img = sideImages[index];
                  final label = sideLabels[index];

                  return Container(
                    width: itemWidth,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: img != null ? Colors.green.shade400 : Colors.grey.shade300,
                        width: img != null ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 6),
                          decoration: BoxDecoration(
                            color: img != null ? Colors.green.shade50 : Colors.grey.shade100,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${index + 1}. $label',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: img != null ? Colors.green.shade900 : Colors.black87,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (img != null)
                                Icon(Icons.check_circle, size: 14, color: Colors.green.shade700),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: detectingImage
                              ? null
                              : () => bukaKameraDenganGarisArahan(startIndex: index),
                          child: SizedBox(
                            height: 86,
                            width: double.infinity,
                            child: img != null
                                ? Image.memory(img, fit: BoxFit.cover)
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add_a_photo_outlined, size: 22, color: Colors.grey.shade500),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Foto $label',
                                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            border: Border(top: BorderSide(color: Colors.grey.shade200)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: detectingImage
                                      ? null
                                      : () => bukaKameraDenganGarisArahan(startIndex: index),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 6),
                                    child: Icon(Icons.camera_alt, size: 16, color: Colors.indigo.shade700),
                                  ),
                                ),
                              ),
                              Container(width: 1, height: 20, color: Colors.grey.shade200),
                              Expanded(
                                child: InkWell(
                                  onTap: detectingImage ? null : () => pilihSatuFotoSlot(index),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 6),
                                    child: Icon(Icons.folder_open, size: 16, color: Colors.teal.shade700),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              );
            },
          ),

          if (detectingImage) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Sedang menganalisis ke-6 sisi fisik iPhone...',
                    style: TextStyle(color: Colors.indigo.shade800, fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ],
            ),
          ],

          if (visionError != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Text(
                visionError!,
                style: TextStyle(color: Colors.red.shade800, fontWeight: FontWeight.w600, fontSize: 12.5),
              ),
            ),
          ],

          if (visionResult != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.green.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check_circle, color: Colors.green.shade700, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Hasil Deteksi 6 Sisi: ${visionResult!.kondisiFisik} (${visionResult!.confidence.toStringAsFixed(1)}%) — Kolom Kondisi Fisik Terkunci',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade900,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Metode: ${visionResult!.metode}',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.black54),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    visionResult!.catatan,
                    style: const TextStyle(fontSize: 12, color: Colors.black87),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ===========================================================================
  // PANEL 2: UPLOAD SCREENSHOT BATTERY HEALTH & MENGENAI / TIPE HP (OPSIONAL)
  // ===========================================================================
  Widget buildOptionalScreenshotCard({required bool isMobile}) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.teal.shade100, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.screenshot_rounded, color: Colors.teal.shade800, size: 22),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Deteksi Otomatis via Screenshot Pengaturan iPhone (Opsional)',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Unggah screenshot Battery Health dan/atau halaman Mengenai (About) untuk mengisi & mengunci kolom otomatis. Biarkan kosong jika ingin mengisi manual.',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final bool isWide = constraints.maxWidth > 680;
              final bhBox = _buildScreenshotBox(
                title: '1. Screenshot Battery Health (Opsional)',
                subtitle: 'Pengaturan > Baterai > Kesehatan Baterai (Kapasitas Maksimum %)',
                icon: Icons.battery_charging_full_rounded,
                accentColor: Colors.teal.shade700,
                imageBytes: bhScreenshotBytes,
                isBusy: detectingBh,
                errorText: bhVisionError,
                successTitle: bhVisionResult?.batteryHealth != null
                    ? 'Terdeteksi: ${bhVisionResult!.batteryHealth}% (${bhVisionResult!.confidence.toStringAsFixed(1)}%)'
                    : null,
                successSubtitle: bhVisionResult?.batteryHealth != null
                    ? '${bhVisionResult!.metode} — Input Battery Health Terkunci'
                    : null,
                onUpload: uploadScreenshotBatteryHealth,
                onRemove: () {
                  setState(() {
                    bhScreenshotBytes = null;
                    bhScreenshotName = null;
                    bhVisionResult = null;
                    bhVisionError = null;
                  });
                },
              );

              final aboutBox = _buildScreenshotBox(
                title: '2. Screenshot Mengenai / Tipe HP (Opsional)',
                subtitle: 'Pengaturan > Umum > Mengenai (Isi Seri & Model otomatis)',
                icon: Icons.info_outline_rounded,
                accentColor: Colors.blue.shade800,
                imageBytes: aboutScreenshotBytes,
                isBusy: detectingAbout,
                errorText: aboutVisionError,
                successTitle: aboutVisionResult?.model != null
                    ? 'Terdeteksi: ${aboutVisionResult!.seri} — ${aboutVisionResult!.model}'
                    : null,
                successSubtitle: aboutVisionResult?.model != null
                    ? '${aboutVisionResult!.metode} — Kolom Seri & Model Terkunci'
                    : null,
                onUpload: uploadScreenshotAbout,
                onRemove: () {
                  setState(() {
                    aboutScreenshotBytes = null;
                    aboutScreenshotName = null;
                    aboutVisionResult = null;
                    aboutVisionError = null;
                  });
                },
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: bhBox),
                    const SizedBox(width: 14),
                    Expanded(child: aboutBox),
                  ],
                );
              }
              return Column(
                children: [
                  bhBox,
                  const SizedBox(height: 12),
                  aboutBox,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildScreenshotBox({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required Uint8List? imageBytes,
    required bool isBusy,
    required String? errorText,
    required String? successTitle,
    required String? successSubtitle,
    required VoidCallback onUpload,
    required VoidCallback onRemove,
  }) {
    final bool hasImage = imageBytes != null;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hasImage ? Colors.green.shade400 : Colors.grey.shade300,
          width: hasImage ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: accentColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
                ),
              ),
              if (hasImage)
                Icon(Icons.lock_rounded, size: 16, color: Colors.green.shade700),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 11.5, color: Colors.black54),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasImage) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    imageBytes,
                    width: 60,
                    height: 86,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ElevatedButton.icon(
                      onPressed: isBusy ? null : onUpload,
                      icon: isBusy
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.upload_rounded, size: 17),
                      label: Text(
                        isBusy
                            ? 'Membaca Screenshot...'
                            : (hasImage ? 'Ganti Screenshot' : 'Upload Screenshot'),
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
                      ),
                    ),
                    if (hasImage) ...[
                      const SizedBox(height: 6),
                      OutlinedButton.icon(
                        onPressed: isBusy ? null : onRemove,
                        icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                        label: const Text(
                          'Hapus (Buka Isi Manual)',
                          style: TextStyle(fontSize: 12, color: Colors.red),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.red.shade200),
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (successTitle != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    successTitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade900,
                    ),
                  ),
                  if (successSubtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      successSubtitle,
                      style: const TextStyle(fontSize: 11, color: Colors.black54),
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (errorText != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Text(
                errorText,
                style: TextStyle(fontSize: 11.5, color: Colors.red.shade800, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResponsivePair(bool isMobile, Widget first, Widget second) {
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          first,
          const SizedBox(height: 14),
          second,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: first),
        const SizedBox(width: 16),
        Expanded(child: second),
      ],
    );
  }

  // ===========================================================================
  // HALAMAN 1: MENU PREDIKSI HARGA
  // ===========================================================================
  Widget buildPrediksiView({required bool isMobile}) {
    final bool isResmiIndonesia = selectedGaransi == 'Resmi Indonesia';
    final currentModels = seriToModels[selectedSeri]!;
    if (!currentModels.contains(selectedModel)) {
      selectedModel = currentModels.first;
    }
    final currentStorages = modelToStorages[selectedModel]!;
    if (!currentStorages.contains(selectedStorage)) {
      selectedStorage = currentStorages.first;
    }
    final currentGaransiList = getAvailableGaransi();
    if (!currentGaransiList.contains(selectedGaransi)) {
      selectedGaransi = currentGaransiList.first;
      selectedSisaGaransi = 0;
    }
    final bhRange = seriToBhRange[selectedSeri]!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 16 : 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Parameter Input Spesifikasi iPhone',
                  style: TextStyle(fontSize: isMobile ? 16.5 : 18, fontWeight: FontWeight.bold),
                ),
                const Divider(height: 24),

                buildVisionScannerCard(isMobile: isMobile),
                const SizedBox(height: 14),

                buildOptionalScreenshotCard(isMobile: isMobile),
                const SizedBox(height: 18),

                // BARIS 1: SERI & MODEL
                _buildResponsivePair(
                  isMobile,
                  DropdownButtonFormField<String>(
                    key: ValueKey('seri_${selectedSeri}_$isDeviceInfoLocked'),
                    value: selectedSeri,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: isDeviceInfoLocked
                          ? 'Seri (Terkunci dari Screenshot)'
                          : 'Seri',
                      border: const OutlineInputBorder(),
                      filled: isDeviceInfoLocked,
                      fillColor: isDeviceInfoLocked ? Colors.grey.shade200 : null,
                      prefixIcon: isDeviceInfoLocked
                          ? const Icon(Icons.lock_outline, size: 18)
                          : null,
                    ),
                    items: seriToModels.keys
                        .map((s) => DropdownMenuItem<String>(value: s, child: Text(s)))
                        .toList(),
                    onChanged: isDeviceInfoLocked
                        ? null
                        : (val) {
                            if (val == null) return;
                            setState(() {
                              selectedSeri = val;
                              selectedModel = seriToModels[selectedSeri]!.first;
                              syncStorageAndWarranty();
                            });
                          },
                  ),
                  DropdownButtonFormField<String>(
                    key: ValueKey('model_${selectedModel}_$isDeviceInfoLocked'),
                    value: selectedModel,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: isDeviceInfoLocked
                          ? 'Model (Terkunci dari Screenshot)'
                          : 'Model',
                      border: const OutlineInputBorder(),
                      filled: isDeviceInfoLocked,
                      fillColor: isDeviceInfoLocked ? Colors.grey.shade200 : null,
                      prefixIcon: isDeviceInfoLocked
                          ? const Icon(Icons.lock_outline, size: 18)
                          : null,
                    ),
                    items: currentModels
                        .map((m) => DropdownMenuItem<String>(value: m, child: Text(m)))
                        .toList(),
                    onChanged: isDeviceInfoLocked
                        ? null
                        : (val) {
                            if (val == null) return;
                            setState(() {
                              selectedModel = val;
                              syncStorageAndWarranty();
                            });
                          },
                  ),
                ),
                SizedBox(height: isMobile ? 14 : 16),

                // BARIS 2: STORAGE & BATTERY HEALTH
                _buildResponsivePair(
                  isMobile,
                  DropdownButtonFormField<String>(
                    key: ValueKey('storage_${selectedModel}_$selectedStorage'),
                    value: selectedStorage,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Storage (${currentStorages.first} - ${currentStorages.last})',
                      border: const OutlineInputBorder(),
                    ),
                    items: currentStorages
                        .map((st) => DropdownMenuItem<String>(value: st, child: Text(st)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => selectedStorage = val);
                    },
                  ),
                  TextField(
                    controller: bhController,
                    enabled: !isBatteryHealthLocked,
                    readOnly: isBatteryHealthLocked,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: isBatteryHealthLocked
                          ? 'Battery Health (%) (Terkunci)'
                          : 'Battery Health (%) [Rek: ${bhRange[0]} - ${bhRange[1]}%]',
                      border: const OutlineInputBorder(),
                      suffixText: '%',
                      filled: isBatteryHealthLocked,
                      fillColor: isBatteryHealthLocked ? Colors.grey.shade200 : null,
                      prefixIcon: isBatteryHealthLocked
                          ? const Icon(Icons.lock_outline, size: 18)
                          : null,
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 14 : 16),

                // BARIS 3: KONDISI FISIK & KELENGKAPAN
                _buildResponsivePair(
                  isMobile,
                  DropdownButtonFormField<String>(
                    key: ValueKey('kondisi_${selectedKondisi}_$isKondisiLocked'),
                    value: selectedKondisi,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: isKondisiLocked
                          ? 'Kondisi Fisik (Terkunci Foto)'
                          : 'Kondisi Fisik',
                      border: const OutlineInputBorder(),
                      filled: isKondisiLocked,
                      fillColor: isKondisiLocked ? Colors.grey.shade200 : null,
                      prefixIcon: isKondisiLocked
                          ? const Icon(Icons.lock_outline, size: 18)
                          : null,
                    ),
                    items: kondisiList
                        .map((k) => DropdownMenuItem<String>(value: k, child: Text(k)))
                        .toList(),
                    onChanged: isKondisiLocked
                        ? null
                        : (val) {
                            if (val != null) setState(() => selectedKondisi = val);
                          },
                  ),
                  DropdownButtonFormField<String>(
                    key: ValueKey('kelengkapan_$selectedKelengkapan'),
                    value: selectedKelengkapan,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Kelengkapan',
                      border: OutlineInputBorder(),
                    ),
                    items: kelengkapanList
                        .map((kl) => DropdownMenuItem<String>(value: kl, child: Text(kl)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => selectedKelengkapan = val);
                    },
                  ),
                ),
                SizedBox(height: isMobile ? 14 : 16),

                // BARIS 4: STATUS GARANSI & SISA GARANSI
                _buildResponsivePair(
                  isMobile,
                  DropdownButtonFormField<String>(
                    key: ValueKey('garansi_${selectedSeri}_$selectedGaransi'),
                    value: selectedGaransi,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Status Garansi',
                      border: OutlineInputBorder(),
                    ),
                    items: currentGaransiList
                        .map((g) => DropdownMenuItem<String>(
                              value: g,
                              child: Text(g),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() {
                        selectedGaransi = val;
                        if (selectedGaransi == 'Ex Internasional') {
                          selectedSisaGaransi = 0;
                        }
                      });
                    },
                  ),
                  isResmiIndonesia
                      ? DropdownButtonFormField<int>(
                          key: ValueKey('sisa_$selectedSisaGaransi'),
                          value: bulanGaransiList.contains(selectedSisaGaransi)
                              ? selectedSisaGaransi
                              : 0,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Sisa Garansi (bln)',
                            border: OutlineInputBorder(),
                          ),
                          items: bulanGaransiList
                              .map((b) => DropdownMenuItem<int>(
                                    value: b,
                                    child: Text(b == 0 ? '0/Habis' : '$b Bulan'),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => selectedSisaGaransi = val);
                            }
                          },
                        )
                      : TextFormField(
                          key: ValueKey('sisa_locked_$selectedGaransi'),
                          enabled: false,
                          initialValue: '- (0 Bulan)',
                          decoration: InputDecoration(
                            labelText: 'Sisa Garansi (bln) - Terkunci',
                            border: const OutlineInputBorder(),
                            filled: true,
                            fillColor: Colors.grey.shade200,
                            prefixIcon: const Icon(Icons.lock_outline, size: 18),
                          ),
                        ),
                ),
                const SizedBox(height: 22),
                ElevatedButton.icon(
                  onPressed: (loading || isAnyVisionBusy) ? null : analyze,
                  icon: loading
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.analytics_outlined),
                  label: Text(
                    loading
                        ? 'Memproses Prediksi XGBoost...'
                        : (isAnyVisionBusy ? 'Menunggu Analisis Gambar...' : 'Hitung Prediksi Harga'),
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Colors.indigo.shade800,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        if (error != null)
          Card(
            color: Colors.red.shade50,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                error!,
                style: TextStyle(color: Colors.red.shade900, fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
          ),

        if (result != null && error == null) ...[
          Card(
            elevation: 3,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: EdgeInsets.all(isMobile ? 16 : 20),
              child: Column(
                children: [
                  Text(
                    'Hasil Prediksi Harga: $selectedModel ($selectedStorage)',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  if (isMobile)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.green.shade400, width: 2),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                'Estimasi Harga (Rp)',
                                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
                              ),
                              const SizedBox(height: 6),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  formatRupiah(result!.estimasiHarga),
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green.shade800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.orange.shade200),
                                ),
                                child: Column(
                                  children: [
                                    const Text(
                                      'Harga Min (Rp)',
                                      style: TextStyle(fontSize: 12, color: Colors.black54),
                                    ),
                                    const SizedBox(height: 4),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        formatRupiah(result!.hargaMin),
                                        style: TextStyle(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.orange.shade900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.blue.shade200),
                                ),
                                child: Column(
                                  children: [
                                    const Text(
                                      'Harga Max (Rp)',
                                      style: TextStyle(fontSize: 12, color: Colors.black54),
                                    ),
                                    const SizedBox(height: 4),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        formatRupiah(result!.hargaMax),
                                        style: TextStyle(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.blue.shade900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.orange.shade200),
                            ),
                            child: Column(
                              children: [
                                const Text('Harga Min (Rp)', style: TextStyle(color: Colors.black54)),
                                const SizedBox(height: 6),
                                Text(
                                  formatRupiah(result!.hargaMin),
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.orange.shade900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.green.shade400, width: 2),
                            ),
                            child: Column(
                              children: [
                                const Text(
                                  'Estimasi Harga (Rp)',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  formatRupiah(result!.estimasiHarga),
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green.shade800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.blue.shade200),
                            ),
                            child: Column(
                              children: [
                                const Text('Harga Max (Rp)', style: TextStyle(color: Colors.black54)),
                                const SizedBox(height: 6),
                                Text(
                                  formatRupiah(result!.hargaMax),
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue.shade900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 18),
                  const Divider(height: 1),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.indigo.shade50.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.indigo.shade100),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Icon(Icons.verified_rounded, color: Colors.indigo.shade700, size: 20),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      'Persentase Keberhasilan Mendapatkan Harga Prediksi:',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.green.shade700,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${result!.persentaseKeberhasilan.toStringAsFixed(1)}%',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: result!.persentaseKeberhasilan / 100,
                            minHeight: 10,
                            backgroundColor: Colors.grey.shade300,
                            valueColor: AlwaysStoppedAnimation(
                              result!.persentaseKeberhasilan >= 85
                                  ? Colors.green.shade600
                                  : Colors.orange.shade600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Tingkat akurasi & peluang mendapatkan harga di pasaran sebesar ${result!.persentaseKeberhasilan.toStringAsFixed(1)}% berdasarkan kecocokan spesifikasi model XGBoost.',
                          style: const TextStyle(fontSize: 11.5, color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          buildStoreButton(
            title: 'WHATSAPP UNTUK JUAL HP di GETLY',
            url: 'http://wa.me/6281367771217',
            imagePath: 'assets/images/wa.jpg',
          ),
        ],
      ],
    );
  }

  // ===========================================================================
  // HALAMAN 2: MENU DATASET & DATABASE
  // ===========================================================================
  Widget buildDatasetView({required bool isMobile}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 16 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Riwayat Prediksi Terbaru',
                        style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: loadData,
                      icon: const Icon(Icons.refresh, size: 17),
                      label: const Text('Muat Ulang', style: TextStyle(fontSize: 12.5)),
                    ),
                  ],
                ),
                const Divider(height: 20),
                historyList.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text('Belum ada riwayat pengujian prediksi di database.'),
                      )
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('Model')),
                            DataColumn(label: Text('Seri')),
                            DataColumn(label: Text('Storage')),
                            DataColumn(label: Text('BH (%)')),
                            DataColumn(label: Text('Kondisi Fisik')),
                            DataColumn(label: Text('Kelengkapan')),
                            DataColumn(label: Text('Status Garansi')),
                            DataColumn(label: Text('Sisa (bln)')),
                            DataColumn(label: Text('Harga Min')),
                            DataColumn(label: Text('Estimasi Harga')),
                            DataColumn(label: Text('Harga Max')),
                          ],
                          rows: historyList.map((item) {
                            final sisa = item['sisa_garansi'] == 0 ? '-' : '${item['sisa_garansi']}';
                            return DataRow(cells: [
                              DataCell(Text('${item['model']}')),
                              DataCell(Text('${item['seri']}')),
                              DataCell(Text('${item['storage']}')),
                              DataCell(Text('${item['battery_health']}%')),
                              DataCell(Text('${item['kondisi_fisik']}')),
                              DataCell(Text('${item['kelengkapan']}')),
                              DataCell(Text('${item['status_garansi']}')),
                              DataCell(Text(sisa)),
                              DataCell(Text(formatRupiah((item['harga_min'] as num).toDouble()))),
                              DataCell(Text(
                                formatRupiah((item['estimasi_harga'] as num).toDouble()),
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                              )),
                              DataCell(Text(formatRupiah((item['harga_max'] as num).toDouble()))),
                            ]);
                          }).toList(),
                        ),
                      ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 16 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isMobile) ...[
                  Text(
                    'Database Referensi Excel ($datasetFilterModel)',
                    style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: ValueKey('filter_$datasetFilterModel'),
                    value: datasetFilterModel,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Filter Model iPhone',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: modelToStorages.keys
                        .map((m) => DropdownMenuItem<String>(value: m, child: Text(m)))
                        .toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() => datasetFilterModel = val);
                      loadData();
                    },
                  ),
                ] else
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Database Referensi Excel ($datasetFilterModel)',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                      SizedBox(
                        width: 240,
                        child: DropdownButtonFormField<String>(
                          key: ValueKey('filter_$datasetFilterModel'),
                          value: datasetFilterModel,
                          decoration: const InputDecoration(
                            labelText: 'Filter Model iPhone',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          items: modelToStorages.keys
                              .map((m) => DropdownMenuItem<String>(value: m, child: Text(m)))
                              .toList(),
                          onChanged: (val) {
                            if (val == null) return;
                            setState(() => datasetFilterModel = val);
                            loadData();
                          },
                        ),
                      ),
                    ],
                  ),
                const Divider(height: 24),
                datasetList.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text('Memuat data dari database...'),
                      )
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('No')),
                            DataColumn(label: Text('Model')),
                            DataColumn(label: Text('Seri')),
                            DataColumn(label: Text('Storage')),
                            DataColumn(label: Text('BH (%)')),
                            DataColumn(label: Text('Kondisi Fisik')),
                            DataColumn(label: Text('Kelengkapan')),
                            DataColumn(label: Text('Status Garansi')),
                            DataColumn(label: Text('Sisa (bln)')),
                            DataColumn(label: Text('Harga Min')),
                            DataColumn(label: Text('Estimasi Harga')),
                            DataColumn(label: Text('Harga Max')),
                          ],
                          rows: datasetList.map((row) {
                            final sisa = row['sisa_garansi'] == 0 ? '-' : '${row['sisa_garansi']}';
                            return DataRow(cells: [
                              DataCell(Text('${row['no']}')),
                              DataCell(Text('${row['model']}')),
                              DataCell(Text('${row['seri']}')),
                              DataCell(Text('${row['storage']}')),
                              DataCell(Text('${row['battery_health']}%')),
                              DataCell(Text('${row['kondisi_fisik']}')),
                              DataCell(Text('${row['kelengkapan']}')),
                              DataCell(Text('${row['status_garansi']}')),
                              DataCell(Text(sisa)),
                              DataCell(Text(formatRupiah((row['harga_min'] as num).toDouble()))),
                              DataCell(Text(
                                formatRupiah((row['estimasi_harga'] as num).toDouble()),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              )),
                              DataCell(Text(formatRupiah((row['harga_max'] as num).toDouble()))),
                            ]);
                          }).toList(),
                        ),
                      ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // HALAMAN 3: MENU TENTANG KAMI
  // ===========================================================================
  Widget buildTentangKamiView({required bool isMobile}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24, vertical: 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0A3D9E), Color(0xFF0F4CC2)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Getly',
            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tempat Jual, Beli, Tukar Tambah\niPhone dan Gadget dengan\nHarga Terbaik Se-Indonesia.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 22),
          ...storeLinks.map(
            (item) => buildStoreButton(
              title: item['title']!,
              url: item['url']!,
              imagePath: item['image']!,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildActivePage({required bool isMobile}) {
    if (selectedMenuIndex == 0) {
      return buildPrediksiView(isMobile: isMobile);
    } else if (selectedMenuIndex == 1) {
      return buildDatasetView(isMobile: isMobile);
    } else {
      return buildTentangKamiView(isMobile: isMobile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isMobile = MediaQuery.of(context).size.width < 768;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: isMobile
          ? AppBar(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              elevation: 1,
              shadowColor: Colors.black.withOpacity(0.08),
              centerTitle: true,
              title: Image.asset(
                'assets/images/getly.png',
                height: 36,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Text(
                    'Getly',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E429F),
                    ),
                  );
                },
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: buildMobileProfileAction(),
                ),
              ],
            )
          : null,
      bottomNavigationBar: isMobile
          ? NavigationBar(
              selectedIndex: selectedMenuIndex,
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              indicatorColor: const Color(0xFFEBF2FF),
              elevation: 8,
              onDestinationSelected: (index) {
                setState(() => selectedMenuIndex = index);
                if (index == 1) {
                  loadData();
                }
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.devices_other_outlined),
                  selectedIcon: Icon(Icons.devices_other_rounded, color: Color(0xFF1E429F)),
                  label: 'Prediksi Harga',
                ),
                NavigationDestination(
                  icon: Icon(Icons.menu_book_outlined),
                  selectedIcon: Icon(Icons.menu_book_rounded, color: Color(0xFF1E429F)),
                  label: 'Dataset',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded, color: Color(0xFF1E429F)),
                  label: 'Tentang Kami',
                ),
              ],
            )
          : null,
      body: isMobile
          ? SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: buildActivePage(isMobile: true),
              ),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                buildSidebar(),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: 72,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border(bottom: BorderSide(color: Colors.grey.shade200, width: 1.5)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Image.asset(
                            'assets/images/getly.png',
                            height: 46,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return const Text(
                                'Getly',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E429F),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 960),
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(24),
                              child: buildActivePage(isMobile: false),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

// =============================================================================
// DIALOG KAMERA 6 SISI DENGAN GARIS ARAHAN (RESPONSIF ANDROID & WEB)
// =============================================================================
class _WebcamSixSidesDialog extends StatefulWidget {
  final List<String> sideLabels;
  final List<Uint8List?> initialPhotos;
  final int initialIndex;

  const _WebcamSixSidesDialog({
    required this.sideLabels,
    required this.initialPhotos,
    required this.initialIndex,
  });

  @override
  State<_WebcamSixSidesDialog> createState() => _WebcamSixSidesDialogState();
}

class _WebcamSixSidesDialogState extends State<_WebcamSixSidesDialog> {
  CameraController? _controller;
  late List<Uint8List?> _photos;
  late int _currentIndex;
  bool _initializing = true;
  bool _capturing = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _photos = List<Uint8List?>.from(widget.initialPhotos);
    _currentIndex = widget.initialIndex;
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _errorMessage = 'Kamera tidak ditemukan pada perangkat ini.';
          _initializing = false;
        });
        return;
      }

      final selectedCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        selectedCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _initializing = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Gagal mengakses kamera. Pastikan izin kamera (Allow) diaktifkan.\nDetail: $e';
          _initializing = false;
        });
      }
    }
  }

  String _getInstructionText(int index) {
    switch (index) {
      case 0:
        return 'Posisikan LAYAR DEPAN iPhone tepat di dalam garis kotak arahan.';
      case 1:
        return 'Posisikan BODI BELAKANG & kamera iPhone tepat di dalam garis kotak arahan.';
      case 2:
        return 'Posisikan SISI ATAS (bezel atas) iPhone sejajar dengan garis bingkai tengah.';
      case 3:
        return 'Posisikan SISI BAWAH (port charger & speaker) sejajar dengan garis bingkai tengah.';
      case 4:
        return 'Posisikan SISI KANAN (tombol power) sejajar dengan garis bingkai vertikal.';
      case 5:
        return 'Posisikan SISI KIRI (tombol volume) sejajar dengan garis bingkai vertikal.';
      default:
        return 'Posisikan iPhone di dalam garis arahan.';
    }
  }

  Future<void> _ambilFotoSisiIni() async {
    if (_controller == null || !_controller!.value.isInitialized || _capturing) return;

    setState(() => _capturing = true);
    try {
      final XFile picture = await _controller!.takePicture();
      final Uint8List bytes = await picture.readAsBytes();
      if (!mounted) return;

      setState(() {
        _photos[_currentIndex] = bytes;
        _capturing = false;
      });

      final nextEmpty = _photos.indexWhere((img) => img == null);
      if (nextEmpty != -1) {
        setState(() => _currentIndex = nextEmpty);
      } else {
        Navigator.of(context).pop(_photos);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Gagal mengambil foto: $e';
          _capturing = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isMobile = MediaQuery.of(context).size.width < 600;
    final int filledCount = _photos.where((p) => p != null).length;
    final String currentSide = widget.sideLabels[_currentIndex];

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 40,
        vertical: 20,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? 16 : 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Foto Sisi $currentSide (${_currentIndex + 1}/6)',
                          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Berikan foto depan, belakang, atas, bawah, kanan, kiri ($filledCount/6 terisi)',
                          style: const TextStyle(fontSize: 11.5, color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(_photos),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(6, (idx) {
                  final bool isCurrent = idx == _currentIndex;
                  final bool isDone = _photos[idx] != null;
                  return ChoiceChip(
                    label: Text(
                      '${idx + 1}. ${widget.sideLabels[idx]}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                        color: isCurrent
                            ? Colors.white
                            : (isDone ? Colors.green.shade900 : Colors.black87),
                      ),
                    ),
                    selected: isCurrent,
                    selectedColor: Colors.indigo.shade800,
                    backgroundColor: isDone ? Colors.green.shade100 : Colors.grey.shade200,
                    onSelected: (_) => setState(() => _currentIndex = idx),
                  );
                }),
              ),
              const SizedBox(height: 12),
              if (_initializing)
                const SizedBox(
                  height: 280,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 12),
                        Text('Menyalakan kamera...'),
                      ],
                    ),
                  ),
                )
              else if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(color: Colors.red.shade900),
                  ),
                )
              else if (_controller != null && _controller!.value.isInitialized)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: isMobile
                        ? (1 / _controller!.value.aspectRatio)
                        : _controller!.value.aspectRatio,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CameraPreview(_controller!),
                        CustomPaint(
                          painter: _PhoneGuideOverlayPainter(sideIndex: _currentIndex),
                        ),
                        Positioned(
                          left: 10,
                          right: 10,
                          bottom: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.72),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _getInstructionText(_currentIndex),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(_photos),
                    child: Text(filledCount == 6 ? 'Selesai & Analisis' : 'Tutup'),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: ElevatedButton.icon(
                      onPressed: (_initializing || _errorMessage != null || _capturing)
                          ? null
                          : _ambilFotoSisiIni,
                      icon: _capturing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.camera, size: 18),
                      label: Text(
                        _capturing ? 'Memotret...' : 'Ambil Foto $currentSide',
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigo.shade800,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhoneGuideOverlayPainter extends CustomPainter {
  final int sideIndex;
  _PhoneGuideOverlayPainter({required this.sideIndex});

  @override
  void paint(Canvas canvas, Size size) {
    double boxWidth;
    double boxHeight;

    if (sideIndex == 0 || sideIndex == 1) {
      boxHeight = size.height * 0.74;
      boxWidth = boxHeight * 0.52;
      if (boxWidth > size.width * 0.75) {
        boxWidth = size.width * 0.75;
      }
    } else if (sideIndex == 2 || sideIndex == 3) {
      boxWidth = size.width * 0.78;
      boxHeight = size.height * 0.24;
    } else {
      boxHeight = size.height * 0.76;
      boxWidth = size.width * 0.24;
    }

    final left = (size.width - boxWidth) / 2;
    final top = (size.height - boxHeight) / 2 - 10;
    final right = left + boxWidth;
    final bottom = top + boxHeight;
    final guideRect = Rect.fromLTRB(left, top, right, bottom);

    final overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(RRect.fromRectAndRadius(guideRect, const Radius.circular(14)))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(
      overlayPath,
      Paint()..color = Colors.black.withOpacity(0.45),
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(guideRect, const Radius.circular(14)),
      Paint()
        ..color = Colors.white.withOpacity(0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final cornerPaint = Paint()
      ..color = const Color(0xFF00E676)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    const double cornerLen = 24.0;

    canvas.drawLine(Offset(left, top + cornerLen), Offset(left, top), cornerPaint);
    canvas.drawLine(Offset(left, top), Offset(left + cornerLen, top), cornerPaint);

    canvas.drawLine(Offset(right - cornerLen, top), Offset(right, top), cornerPaint);
    canvas.drawLine(Offset(right, top), Offset(right, top + cornerLen), cornerPaint);

    canvas.drawLine(Offset(left, bottom - cornerLen), Offset(left, bottom), cornerPaint);
    canvas.drawLine(Offset(left, bottom), Offset(left + cornerLen, bottom), cornerPaint);

    canvas.drawLine(Offset(right - cornerLen, bottom), Offset(right, bottom), cornerPaint);
    canvas.drawLine(Offset(right, bottom), Offset(right, bottom - cornerLen), cornerPaint);

    final center = guideRect.center;
    final crossPaint = Paint()
      ..color = const Color(0xFF00E676).withOpacity(0.75)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(center.dx - 12, center.dy), Offset(center.dx + 12, center.dy), crossPaint);
    canvas.drawLine(Offset(center.dx, center.dy - 12), Offset(center.dx, center.dy + 12), crossPaint);
  }

  @override
  bool shouldRepaint(covariant _PhoneGuideOverlayPainter oldDelegate) {
    return oldDelegate.sideIndex != sideIndex;
  }
}