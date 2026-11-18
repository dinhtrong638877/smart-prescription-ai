import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

import 'database/database_helper.dart';
import 'services/notification_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SmartPrescriptionApp());
}

const Color primaryColor = Color(0xFF159E91);
const Color backgroundColor = Color(0xFFF5F8F8);

// ======================================================
// APP
// ======================================================

class SmartPrescriptionApp extends StatelessWidget {
  const SmartPrescriptionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Prescription AI',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: backgroundColor,
        colorScheme: ColorScheme.fromSeed(seedColor: primaryColor),
      ),
      home: const MainNavigation(),
    );
  }
}

// ======================================================
// ĐIỀU HƯỚNG CHÍNH
// ======================================================

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int selectedIndex = 0;

  final GlobalKey<_HistoryPageState> historyKey =
      GlobalKey<_HistoryPageState>();

  final GlobalKey<_ReminderPageState> reminderKey =
      GlobalKey<_ReminderPageState>();

  late final List<Widget> pages = [
    HomePage(
      onNavigate: _selectTab,
      onOpenMedicineManagement: _openMedicineManagement,
    ),
    ScanPage(
      onSaved: () {
        historyKey.currentState?.loadHistory();
      },
    ),
    ReminderPage(key: reminderKey),
    HistoryPage(key: historyKey),
    const ProfilePage(),
  ];

  final List<String> titles = [
    'Trang chủ',
    'Quét đơn thuốc',
    'Nhắc uống thuốc',
    'Lịch sử đơn thuốc',
    'Hồ sơ cá nhân',
  ];

  void _selectTab(int index) {
    if (!mounted) return;
    setState(() {
      selectedIndex = index;
    });

    if (index == 2) {
      reminderKey.currentState?.loadReminders();
    }
    if (index == 3) {
      historyKey.currentState?.loadHistory();
    }
  }

  Future<void> _openMedicineManagement() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MedicineManagementPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          titles[selectedIndex],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Cài đặt và bảo mật',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DataSettingsPage(),
                ),
              );
              if (!mounted) return;
              historyKey.currentState?.loadHistory();
              reminderKey.currentState?.loadReminders();
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: _selectTab,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFDDF3EF),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Trang chủ',
          ),
          NavigationDestination(
            icon: Icon(Icons.document_scanner_outlined),
            selectedIcon: Icon(Icons.document_scanner),
            label: 'Quét đơn',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_none),
            selectedIcon: Icon(Icons.notifications_active),
            label: 'Nhắc thuốc',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            selectedIcon: Icon(Icons.history),
            label: 'Lịch sử',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Cá nhân',
          ),
        ],
      ),
    );
  }
}


// ======================================================
// TRANG CHỦ
// ======================================================

class HomePage extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  final VoidCallback onOpenMedicineManagement;

  const HomePage({
    super.key,
    required this.onNavigate,
    required this.onOpenMedicineManagement,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF159E91), Color(0xFF48BBA9)],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.health_and_safety, color: Colors.white, size: 42),
                SizedBox(height: 15),
                Text(
                  'Chăm sóc sức khỏe\nthông minh hơn!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'AI hỗ trợ đọc đơn thuốc và quản lý thuốc.',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Chức năng chính',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          FeatureCard(
            icon: Icons.document_scanner,
            title: 'Quét đơn thuốc bằng AI',
            description: 'Nhận diện thông tin từ ảnh đơn thuốc.',
            color: const Color(0xFFE1F4F0),
            onTap: () => onNavigate(1),
          ),
          FeatureCard(
            icon: Icons.notifications_active_outlined,
            title: 'Nhắc uống thuốc',
            description: 'Theo dõi lịch uống thuốc mỗi ngày.',
            color: const Color(0xFFEAF0FC),
            onTap: () => onNavigate(2),
          ),
          FeatureCard(
            icon: Icons.medical_services_outlined,
            title: 'Quản lý thuốc',
            description: 'Theo dõi các loại thuốc đang sử dụng.',
            color: const Color(0xFFFFF1DF),
            onTap: onOpenMedicineManagement,
          ),
          FeatureCard(
            icon: Icons.history,
            title: 'Lịch sử đơn thuốc',
            description: 'Xem lại các đơn thuốc đã lưu.',
            color: const Color(0xFFF0EAF8),
            onTap: () => onNavigate(3),
          ),
        ],
      ),
    );
  }
}

class FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final VoidCallback onTap;

  const FeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: color,
                  child: Icon(icon, color: primaryColor),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        description,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.grey),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ======================================================
// QUẢN LÝ THUỐC
// ======================================================

class MedicineManagementPage extends StatefulWidget {
  const MedicineManagementPage({super.key});

  @override
  State<MedicineManagementPage> createState() =>
      _MedicineManagementPageState();
}

class _MedicineManagementPageState extends State<MedicineManagementPage> {
  List<Map<String, dynamic>> medicines = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadMedicines();
  }

  Future<void> loadMedicines() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final prescriptions =
          await DatabaseHelper.instance.getPrescriptions();
      final List<Map<String, dynamic>> result = [];

      for (final prescription in prescriptions) {
        final items = prescription['medicines'] as List? ?? [];
        for (final item in items) {
          if (item is! Map) continue;
          final medicine = Map<String, dynamic>.from(item);
          final name = medicine['name']?.toString().trim() ?? '';
          if (name.isEmpty) continue;

          result.add({
            ...medicine,
            'prescription_id': prescription['id'],
            'patient_name': prescription['patient_name'] ?? '',
            'diagnosis': prescription['diagnosis'] ?? '',
          });
        }
      }

      if (!mounted) return;
      setState(() {
        medicines = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Không thể tải danh sách thuốc: $e';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text(
          'Quản lý thuốc',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: loadMedicines,
        child: isLoading
            ? ListView(
                children: const [
                  SizedBox(height: 180),
                  Center(child: CircularProgressIndicator()),
                ],
              )
            : errorMessage != null
                ? ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          errorMessage!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  )
                : medicines.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 130),
                          Icon(
                            Icons.medication_outlined,
                            size: 64,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 14),
                          Center(
                            child: Text(
                              'Chưa có thuốc nào. Hãy quét và lưu đơn thuốc trước.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: medicines.length,
                        itemBuilder: (context, index) {
                          final medicine = medicines[index];
                          final details = <String>[
                            if ((medicine['strength'] ?? '').toString().isNotEmpty)
                              'Hàm lượng: ${medicine['strength']}',
                            if ((medicine['dosage'] ?? '').toString().isNotEmpty)
                              'Liều dùng: ${medicine['dosage']}',
                            if ((medicine['frequency'] ?? '').toString().isNotEmpty)
                              'Số lần dùng: ${medicine['frequency']}',
                            if ((medicine['time'] ?? '').toString().isNotEmpty)
                              'Thời điểm: ${medicine['time']}',
                            if ((medicine['duration'] ?? '').toString().isNotEmpty)
                              'Thời gian: ${medicine['duration']}',
                          ];

                          return Card(
                            color: Colors.white,
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: Color(0xFFDDF3EF),
                                child: Icon(
                                  Icons.medication,
                                  color: primaryColor,
                                ),
                              ),
                              title: Text(
                                medicine['name'].toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                details.isEmpty
                                    ? 'Đơn thuốc #${medicine['prescription_id']}'
                                    : details.join('\n'),
                              ),
                              isThreeLine: details.length > 1,
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}


// ======================================================
// QUÉT VÀ CHỈNH SỬA ĐƠN THUỐC
// ======================================================

class ScanPage extends StatefulWidget {
  final VoidCallback? onSaved;

  const ScanPage({
    super.key,
    this.onSaved,
  });

  @override
  State<ScanPage> createState() => _ScanPageState();
}
class _ScanPageState extends State<ScanPage> {
  static const String apiUrl =
      'http://10.0.2.2:8000/analyze-prescription';

  final ImagePicker picker = ImagePicker();

  File? selectedImage;
  bool isLoading = false;
  bool isSaving = false;
  String? errorMessage;

  Map<String, dynamic>? result;

  final patientController = TextEditingController();
  final hospitalController = TextEditingController();
  final diagnosisController = TextEditingController();
  final notesController = TextEditingController();

  final List<Map<String, TextEditingController>> medicineControllers = [];

  @override
  void dispose() {
    patientController.dispose();
    hospitalController.dispose();
    diagnosisController.dispose();
    notesController.dispose();
    clearMedicineControllers();
    super.dispose();
  }

  void clearMedicineControllers() {
    for (final medicine in medicineControllers) {
      for (final controller in medicine.values) {
        controller.dispose();
      }
    }
    medicineControllers.clear();
  }

  void loadResult(Map<String, dynamic> data) {
    clearMedicineControllers();

    patientController.text =
        data['patient_name']?.toString() ?? '';
    hospitalController.text =
        data['hospital']?.toString() ?? '';
    diagnosisController.text =
        data['diagnosis']?.toString() ?? '';
    notesController.text =
        data['general_notes']?.toString() ?? '';

    final medicines = data['medicines'];

    if (medicines is List) {
      for (final item in medicines) {
        if (item is! Map) continue;

        final medicine = Map<String, dynamic>.from(item);

        medicineControllers.add({
          'name': TextEditingController(
            text: medicine['name']?.toString() ?? '',
          ),
          'strength': TextEditingController(
            text: medicine['strength']?.toString() ?? '',
          ),
          'dosage': TextEditingController(
            text: medicine['dosage']?.toString() ?? '',
          ),
          'frequency': TextEditingController(
            text: medicine['frequency']?.toString() ?? '',
          ),
          'time': TextEditingController(
            text: medicine['time']?.toString() ?? '',
          ),
          'duration': TextEditingController(
            text: medicine['duration']?.toString() ?? '',
          ),
          'note': TextEditingController(
            text: medicine['note']?.toString() ?? '',
          ),
        });
      }
    }
  }

  Future<void> pickImage(ImageSource source) async {
    try {
      final image = await picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 2000,
      );

      if (image == null) return;

      setState(() {
        selectedImage = File(image.path);
        result = null;
        errorMessage = null;
      });
    } catch (e) {
      setState(() {
        errorMessage = 'Không thể chọn ảnh: $e';
      });
    }
  }

  Future<void> analyzePrescription() async {
    if (selectedImage == null) {
      setState(() {
        errorMessage = 'Vui lòng chọn ảnh đơn thuốc.';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
      result = null;
    });

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse(apiUrl),
      );

      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          selectedImage!.path,
        ),
      );

      final streamed = await request.send().timeout(
        const Duration(seconds: 210),
      );

      final response = await http.Response.fromStream(streamed);
      final decoded = jsonDecode(response.body);

      if (decoded is! Map) {
        throw Exception('Dữ liệu trả về không hợp lệ.');
      }

      if (response.statusCode != 200 ||
          decoded['success'] != true) {
        throw Exception(
          decoded['message'] ??
              decoded['detail'] ??
              'Phân tích thất bại.',
        );
      }

      final data = decoded['data'];

      if (data is! Map) {
        throw Exception('Không có dữ liệu đơn thuốc.');
      }

      final parsed = Map<String, dynamic>.from(data);

      loadResult(parsed);

      if (!mounted) return;

      setState(() {
        result = parsed;
      });
    } on SocketException {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Không thể kết nối Backend.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Lỗi phân tích: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Map<String, dynamic> buildPrescriptionData() {
    final medicines = medicineControllers.map((medicine) {
      return {
        for (final entry in medicine.entries)
          entry.key: entry.value.text.trim(),
      };
    }).toList();

    return {
      'patient_name': patientController.text.trim(),
      'hospital': hospitalController.text.trim(),
      'diagnosis': diagnosisController.text.trim(),
      'general_notes': notesController.text.trim(),
      'medicines': medicines,
    };
  }

  Future<void> savePrescription() async {
    if (medicineControllers.isEmpty) {
      setState(() {
        errorMessage = 'Không có thuốc để lưu.';
      });
      return;
    }

    for (final medicine in medicineControllers) {
      if (medicine['name']!.text.trim().isEmpty) {
        setState(() {
          errorMessage = 'Vui lòng nhập tên cho tất cả thuốc.';
        });
        return;
      }
    }

    setState(() {
      isSaving = true;
      errorMessage = null;
    });

    try {
      final data = buildPrescriptionData();

      final id = await DatabaseHelper.instance.savePrescription(data);

      if (!mounted) return;

      // Cập nhật lịch sử ngay sau khi lưu thành công.
      widget.onSaved?.call();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã lưu đơn thuốc thành công! Mã đơn: $id'),
          backgroundColor: primaryColor,
        ),
      );

      setState(() {
        result = null;
        selectedImage = null;
        clearMedicineControllers();
        patientController.clear();
        hospitalController.clear();
        diagnosisController.clear();
        notesController.clear();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'Không thể lưu đơn thuốc: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  Widget inputField(
    String label,
    TextEditingController controller,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: const Color(0xFFF8FAFA),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget medicineEditor(int index) {
    final medicine = medicineControllers[index];

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Thuốc ${index + 1}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  setState(() {
                    for (final controller in medicine.values) {
                      controller.dispose();
                    }
                    medicineControllers.removeAt(index);
                  });
                },
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                ),
              ),
            ],
          ),
          inputField('Tên thuốc', medicine['name']!),
          inputField('Hàm lượng', medicine['strength']!),
          inputField('Liều dùng', medicine['dosage']!),
          inputField('Số lần dùng', medicine['frequency']!),
          inputField('Thời điểm uống', medicine['time']!),
          inputField('Thời gian sử dụng', medicine['duration']!),
          inputField('Ghi chú', medicine['note']!),
        ],
      ),
    );
  }

  Widget resultEditor() {
    if (result == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        const Text(
          'KIỂM TRA VÀ XÁC NHẬN ĐƠN THUỐC',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Bạn có thể chỉnh sửa thông tin AI nhận diện trước khi lưu.',
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              inputField('Tên bệnh nhân', patientController),
              inputField('Bệnh viện', hospitalController),
              inputField('Chẩn đoán', diagnosisController),
              inputField('Lưu ý chung', notesController),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'DANH SÁCH THUỐC',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 12),
        ...List.generate(
          medicineControllers.length,
          medicineEditor,
        ),
        OutlinedButton.icon(
          onPressed: () {
            setState(() {
              medicineControllers.add({
                'name': TextEditingController(),
                'strength': TextEditingController(),
                'dosage': TextEditingController(),
                'frequency': TextEditingController(),
                'time': TextEditingController(),
                'duration': TextEditingController(),
                'note': TextEditingController(),
              });
            });
          },
          icon: const Icon(Icons.add),
          label: const Text('Thêm thuốc'),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: isSaving ? null : savePrescription,
          icon: const Icon(Icons.save),
          label: Text(
            isSaving ? 'Đang lưu...' : 'XÁC NHẬN VÀ LƯU ĐƠN THUỐC',
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.all(17),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'AI có thể đọc sai chữ hoặc liều lượng. Hãy đối chiếu '
          'với đơn gốc và xác nhận với bác sĩ hoặc dược sĩ.',
          style: TextStyle(color: Colors.red, fontSize: 12),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Phân tích đơn thuốc bằng AI',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Chọn ảnh đơn thuốc để Gemini nhận diện thông tin.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 20),
          Container(
            height: 250,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: selectedImage == null
                ? const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.document_scanner_outlined,
                        size: 65,
                        color: primaryColor,
                      ),
                      SizedBox(height: 12),
                      Text('Chưa chọn ảnh đơn thuốc'),
                    ],
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.file(
                      selectedImage!,
                      fit: BoxFit.contain,
                    ),
                  ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: isLoading
                ? null
                : () => pickImage(ImageSource.gallery),
            icon: const Icon(Icons.photo_library),
            label: const Text('Chọn ảnh từ thư viện'),
          ),
          OutlinedButton.icon(
            onPressed: isLoading
                ? null
                : () => pickImage(ImageSource.camera),
            icon: const Icon(Icons.camera_alt),
            label: const Text('Chụp ảnh đơn thuốc'),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: isLoading ? null : analyzePrescription,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('PHÂN TÍCH BẰNG AI'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(16),
            ),
          ),
          if (isLoading) ...[
            const SizedBox(height: 18),
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 8),
            const Text(
              'Gemini đang phân tích đơn thuốc...',
              textAlign: TextAlign.center,
            ),
          ],
          if (errorMessage != null) ...[
            const SizedBox(height: 15),
            Text(
              errorMessage!,
              style: const TextStyle(color: Colors.red),
            ),
          ],
          resultEditor(),
        ],
      ),
    );
  }
}
// ======================================================
// LỊCH SỬ ĐƠN THUỐC
// ======================================================

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<Map<String, dynamic>> prescriptions = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  Future<void> loadHistory() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data =
          await DatabaseHelper.instance.getPrescriptions();

      if (!mounted) return;

      setState(() {
        prescriptions = data;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Không thể tải lịch sử: $e';
        isLoading = false;
      });
    }
  }

  Future<void> deleteItem(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa đơn thuốc?'),
        content: const Text(
          'Bạn có chắc muốn xóa đơn thuốc này không?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Xóa',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await DatabaseHelper.instance.deletePrescription(id);
      await loadHistory();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã xóa đơn thuốc.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể xóa: $e')),
      );
    }
  }

  void showDetails(Map<String, dynamic> prescription) {
    final medicines = prescription['medicines'] as List? ?? [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Đơn thuốc #${prescription['id']}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    'Bệnh nhân: ${prescription['patient_name'] ?? ''}',
                  ),
                  Text(
                    'Bệnh viện: ${prescription['hospital'] ?? ''}',
                  ),
                  Text(
                    'Chẩn đoán: ${prescription['diagnosis'] ?? ''}',
                  ),
                  const Divider(height: 28),
                  const Text(
                    'Danh sách thuốc',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  ...medicines.map((medicine) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.medication,
                        color: primaryColor,
                      ),
                      title: Text(medicine['name'] ?? ''),
                      subtitle: Text(
                        'Hàm lượng: ${medicine['strength'] ?? ''}\n'
                        'Liều dùng: ${medicine['dosage'] ?? ''}\n'
                        'Thời điểm: ${medicine['time'] ?? ''}',
                      ),
                    );
                  }),
                  const SizedBox(height: 15),
                  Text(
                    'Lưu ý: ${prescription['general_notes'] ?? ''}',
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: loadHistory,
      child: isLoading
          ? ListView(
              children: const [
                SizedBox(height: 180),
                Center(child: CircularProgressIndicator()),
              ],
            )
          : errorMessage != null
              ? ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(errorMessage!),
                    ),
                  ],
                )
              : prescriptions.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 130),
                        Icon(
                          Icons.folder_open,
                          size: 65,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 15),
                        Center(
                          child: Text(
                            'Chưa có đơn thuốc nào được lưu.',
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: prescriptions.length,
                      itemBuilder: (context, index) {
                        final item = prescriptions[index];
                        final medicines =
                            item['medicines'] as List? ?? [];

                        return Card(
                          color: Colors.white,
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFFDDF3EF),
                              child: Icon(
                                Icons.receipt_long,
                                color: primaryColor,
                              ),
                            ),
                            title: Text(
                              item['diagnosis']?.toString().isNotEmpty == true
                                  ? item['diagnosis'].toString()
                                  : 'Đơn thuốc #${item['id']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              '${item['patient_name'] ?? 'Chưa có tên'}'
                              '\n${medicines.length} loại thuốc',
                            ),
                            isThreeLine: true,
                            onTap: () => showDetails(item),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed: () =>
                                  deleteItem(item['id'] as int),
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
// ======================================================
// NHẮC THUỐC VÀ THEO DÕI UỐNG THUỐC
// ======================================================

class ReminderPage extends StatefulWidget {
  const ReminderPage({super.key});

  @override
  State<ReminderPage> createState() => _ReminderPageState();
}

class _ReminderPageState extends State<ReminderPage> {
  List<Map<String, dynamic>> reminders = [];
  List<Map<String, dynamic>> savedMedicines = [];
  Map<int, Map<String, dynamic>> todayLogs = {};
  List<Map<String, dynamic>> adherenceHistory = [];
  bool isLoading = true;
  bool isSaving = false;
  bool isLoadingHistory = false;
  String? errorMessage;

  String get todayKey {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    loadReminders();
  }

  Future<void> loadReminders() async {
    if (!mounted) return;
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await DatabaseHelper.instance.getReminders();
      final prescriptions = await DatabaseHelper.instance.getPrescriptions();
      final logs = await DatabaseHelper.instance.getAdherenceForDate(todayKey);
      final history = await DatabaseHelper.instance.getAdherenceHistory(limit: 30);

      final List<Map<String, dynamic>> medicineItems = [];
      for (final prescription in prescriptions) {
        final medicines = prescription['medicines'] as List? ?? [];
        for (var i = 0; i < medicines.length; i++) {
          final medicine = Map<String, dynamic>.from(medicines[i] as Map);
          final name = medicine['name']?.toString().trim() ?? '';
          if (name.isEmpty) continue;
          medicineItems.add({
            'key': '${prescription['id']}_${i}_$name',
            'prescription_id': prescription['id'],
            'name': name,
            'strength': medicine['strength']?.toString() ?? '',
            'dosage': medicine['dosage']?.toString() ?? '',
            'frequency': medicine['frequency']?.toString() ?? '',
            'time': medicine['time']?.toString() ?? '',
          });
        }
      }

      final Map<int, Map<String, dynamic>> logMap = {};
      for (final log in logs) {
        final reminderId = log['reminder_id'];
        if (reminderId is int) logMap[reminderId] = log;
      }

      if (!mounted) return;
      setState(() {
        reminders = data;
        savedMedicines = medicineItems;
        todayLogs = logMap;
        adherenceHistory = history;
        isLoading = false;
      });

      // Khôi phục các thông báo còn bật sau khi mở lại ứng dụng.
      for (final reminder in data) {
        if ((reminder['enabled'] as int? ?? 0) == 1) {
          await NotificationService.instance.scheduleDailyReminder(
            id: reminder['id'] as int,
            medicineName: reminder['medicine_name'].toString(),
            hour: reminder['hour'] as int,
            minute: reminder['minute'] as int,
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = 'Không thể tải dữ liệu nhắc thuốc: $e';
      });
    }
  }

  String formatTime(int hour, int minute) {
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  Future<void> showAddReminderDialog() async {
    if (savedMedicines.isEmpty) {
      await _showManualReminderDialog();
      return;
    }

    String selectedKey = savedMedicines.first['key'] as String;
    TimeOfDay selectedTime = TimeOfDay.now();
    selectedTime = TimeOfDay(
      hour: selectedTime.hour,
      minute: ((selectedTime.minute ~/ 5) + 1) * 5 % 60,
    );

    final selected = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final selectedMedicine = savedMedicines.firstWhere(
              (item) => item['key'] == selectedKey,
            );
            return AlertDialog(
              title: const Text('Tạo lịch nhắc thuốc'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Chọn thuốc từ đơn đã lưu'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: selectedKey,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.medication_outlined),
                    ),
                    items: savedMedicines.map((medicine) {
                      final label = '${medicine['name']} ${medicine['strength']}'.trim();
                      return DropdownMenuItem<String>(
                        value: medicine['key'] as String,
                        child: Text(label, overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) setDialogState(() => selectedKey = value);
                    },
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: selectedTime,
                      );
                      if (picked != null) setDialogState(() => selectedTime = picked);
                    },
                    icon: const Icon(Icons.access_time),
                    label: Text('Giờ uống: ${selectedTime.format(context)}'),
                  ),
                  if ((selectedMedicine['dosage'] as String).isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Liều trong đơn: ${selectedMedicine['dosage']}',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                  const SizedBox(height: 8),
                  const Text(
                    'Lịch sẽ lặp lại mỗi ngày vào giờ đã chọn.',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Hủy'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, {
                    ...selectedMedicine,
                    'hour': selectedTime.hour,
                    'minute': selectedTime.minute,
                  }),
                  child: const Text('Tiếp tục'),
                ),
              ],
            );
          },
        );
      },
    );

    if (selected == null) return;
    await _saveReminder(
      medicineName: selected['name'].toString(),
      prescriptionId: selected['prescription_id'] as int?,
      hour: selected['hour'] as int,
      minute: selected['minute'] as int,
    );
  }

  Future<void> _showManualReminderDialog() async {
    final controller = TextEditingController();
    TimeOfDay selectedTime = TimeOfDay.now();
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Tạo lịch nhắc thuốc'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Bạn chưa có thuốc trong lịch sử. Có thể nhập tên thuốc để tạo lịch.'),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    labelText: 'Tên thuốc',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.medication_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showTimePicker(context: context, initialTime: selectedTime);
                    if (picked != null) setDialogState(() => selectedTime = picked);
                  },
                  icon: const Icon(Icons.access_time),
                  label: Text('Giờ uống: ${selectedTime.format(context)}'),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Hủy')),
              FilledButton(
                onPressed: () {
                  if (controller.text.trim().isEmpty) return;
                  Navigator.pop(dialogContext, {
                    'name': controller.text.trim(),
                    'hour': selectedTime.hour,
                    'minute': selectedTime.minute,
                  });
                },
                child: const Text('Lưu lịch'),
              ),
            ],
          ),
        );
      },
    );
    controller.dispose();
    if (result == null) return;
    await _saveReminder(
      medicineName: result['name'] as String,
      hour: result['hour'] as int,
      minute: result['minute'] as int,
    );
  }

  Future<void> _saveReminder({
    required String medicineName,
    int? prescriptionId,
    required int hour,
    required int minute,
  }) async {
    setState(() => isSaving = true);
    try {
      final id = await DatabaseHelper.instance.saveReminder(
        prescriptionId: prescriptionId,
        medicineName: medicineName,
        hour: hour,
        minute: minute,
      );
      await NotificationService.instance.scheduleDailyReminder(
        id: id,
        medicineName: medicineName,
        hour: hour,
        minute: minute,
      );
      await loadReminders();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã tạo lịch nhắc $medicineName lúc ${formatTime(hour, minute)}.'),
          backgroundColor: primaryColor,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể tạo lịch nhắc: $e')),
      );
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Future<void> toggleReminder(Map<String, dynamic> reminder, bool enabled) async {
    final id = reminder['id'] as int;
    try {
      await DatabaseHelper.instance.updateReminderStatus(id, enabled);
      if (enabled) {
        await NotificationService.instance.scheduleDailyReminder(
          id: id,
          medicineName: reminder['medicine_name'].toString(),
          hour: reminder['hour'] as int,
          minute: reminder['minute'] as int,
        );
      } else {
        await NotificationService.instance.cancelReminder(id);
      }
      await loadReminders();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể cập nhật lịch nhắc: $e')),
      );
    }
  }

  Future<void> removeReminder(Map<String, dynamic> reminder) async {
    final id = reminder['id'] as int;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa lịch nhắc?'),
        content: Text('Xóa lịch nhắc ${reminder['medicine_name']}? Lịch sử uống thuốc đã ghi nhận sẽ được giữ lại.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Hủy')),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await NotificationService.instance.cancelReminder(id);
      await DatabaseHelper.instance.deleteReminder(id);
      await loadReminders();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã xóa lịch nhắc thuốc.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Không thể xóa lịch nhắc: $e')));
    }
  }
    Future<void> updateAdherence(Map<String, dynamic> reminder, String status) async {
    final id = reminder['id'] as int;
    try {
      await DatabaseHelper.instance.recordAdherence(
        reminderId: id,
        medicineName: reminder['medicine_name'].toString(),
        scheduledDate: todayKey,
        scheduledHour: reminder['hour'] as int,
        scheduledMinute: reminder['minute'] as int,
        status: status,
      );
      final logs = await DatabaseHelper.instance.getAdherenceForDate(todayKey);
      final history = await DatabaseHelper.instance.getAdherenceHistory(limit: 30);
      final Map<int, Map<String, dynamic>> logMap = {};
      for (final log in logs) {
        final reminderId = log['reminder_id'];
        if (reminderId is int) logMap[reminderId] = log;
      }
      if (!mounted) return;
      setState(() {
        todayLogs = logMap;
        adherenceHistory = history;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(status == 'taken' ? 'Đã ghi nhận bạn đã uống thuốc.' : 'Đã ghi nhận bỏ lỡ liều thuốc.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Không thể lưu ghi nhận: $e')));
    }
  }

  Future<void> showAdherenceHistory() async {
    setState(() => isLoadingHistory = true);
    try {
      final history = await DatabaseHelper.instance.getAdherenceHistory(limit: 100);
      if (!mounted) return;
      setState(() {
        adherenceHistory = history;
        isLoadingHistory = false;
      });
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (sheetContext) {
          return SafeArea(
            child: SizedBox(
              height: MediaQuery.of(sheetContext).size.height * 0.75,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text('Lịch sử uống thuốc', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                        ),
                        IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close)),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: adherenceHistory.isEmpty
                        ? const Center(child: Text('Chưa có dữ liệu theo dõi.'))
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: adherenceHistory.length,
                            separatorBuilder: (_, _) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final log = adherenceHistory[index];
                              final taken = log['status'] == 'taken';
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(taken ? Icons.check_circle : Icons.cancel, color: taken ? Colors.green : Colors.red),
                                title: Text(log['medicine_name'].toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text('${log['scheduled_date']} · ${formatTime(log['scheduled_hour'] as int, log['scheduled_minute'] as int)}'),
                                trailing: Text(taken ? 'Đã uống' : 'Bỏ lỡ', style: TextStyle(color: taken ? Colors.green : Colors.red, fontWeight: FontWeight.bold)),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoadingHistory = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Không thể tải lịch sử: $e')));
    }
  }

  Widget buildReminderCard(Map<String, dynamic> reminder) {
    final enabled = (reminder['enabled'] as int? ?? 0) == 1;
    final hour = reminder['hour'] as int;
    final minute = reminder['minute'] as int;
    final id = reminder['id'] as int;
    final log = todayLogs[id];
    final status = log?['status']?.toString();
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: enabled ? const Color(0xFFDDF3EF) : Colors.grey.shade200,
                  child: Icon(Icons.medication_outlined, color: enabled ? primaryColor : Colors.grey),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(reminder['medicine_name'].toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text('${formatTime(hour, minute)} · Lặp lại hằng ngày', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      Text(enabled ? 'Đang bật' : 'Đang tắt', style: TextStyle(color: enabled ? primaryColor : Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
                Switch(
                  value: enabled,
                  activeThumbColor: primaryColor,
                  onChanged: (value) => toggleReminder(reminder, value),
                ),
                IconButton(
                  tooltip: 'Xóa lịch',
                  onPressed: () => removeReminder(reminder),
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                ),
              ],
            ),
            const Divider(height: 22),
            Row(
              children: [
                const Expanded(child: Text('Ghi nhận hôm nay', style: TextStyle(fontWeight: FontWeight.w600))),
                Text(
                  status == 'taken' ? 'Đã uống' : status == 'missed' ? 'Bỏ lỡ' : 'Chưa ghi nhận',
                  style: TextStyle(
                    color: status == 'taken' ? Colors.green : status == 'missed' ? Colors.red : Colors.grey,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: !enabled ? null : () => updateAdherence(reminder, 'taken'),
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: const Text('Đã uống'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.green.shade700,
                      side: BorderSide(color: status == 'taken' ? Colors.green : Colors.green.shade200),
                      backgroundColor: status == 'taken' ? Colors.green.shade50 : null,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: !enabled ? null : () => updateAdherence(reminder, 'missed'),
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Bỏ lỡ'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                      side: BorderSide(color: status == 'missed' ? Colors.red : Colors.red.shade200),
                      backgroundColor: status == 'missed' ? Colors.red.shade50 : null,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final takenCount = todayLogs.values.where((log) => log['status'] == 'taken').length;
    final missedCount = todayLogs.values.where((log) => log['status'] == 'missed').length;
    final trackedCount = takenCount + missedCount;
    final adherenceRate = trackedCount == 0 ? 0 : (takenCount * 100 / trackedCount).round();

    return RefreshIndicator(
      onRefresh: loadReminders,
      child: isLoading
          ? ListView(children: const [SizedBox(height: 180), Center(child: CircularProgressIndicator())])
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF159E91), Color(0xFF48BBA9)]),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.notifications_active, color: Colors.white, size: 34),
                      SizedBox(height: 10),
                      Text('Đừng quên uống thuốc đúng giờ', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      SizedBox(height: 5),
                      Text('Tạo lịch nhắc, ghi nhận đã uống hoặc bỏ lỡ và theo dõi thói quen dùng thuốc.', style: TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Lịch nhắc của bạn', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Text('${reminders.length} lịch', style: const TextStyle(color: Colors.grey)),
                  ],
                ),
                const SizedBox(height: 12),
                if (errorMessage != null) Text(errorMessage!, style: const TextStyle(color: Colors.red)),
                if (reminders.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                    child: const Column(
                      children: [
                        Icon(Icons.alarm_add_outlined, size: 48, color: Colors.grey),
                        SizedBox(height: 10),
                        Text('Bạn chưa có lịch nhắc thuốc nào.', style: TextStyle(fontWeight: FontWeight.w600)),
                        SizedBox(height: 5),
                        Text('Nhấn nút bên dưới để tạo lịch đầu tiên.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  )
                else
                  ...reminders.map(buildReminderCard),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: isSaving ? null : showAddReminderDialog,
                  icon: isSaving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.add_alarm),
                  label: Text(isSaving ? 'Đang lưu...' : 'THÊM LỊCH NHẮC THUỐC'),
                  style: FilledButton.styleFrom(backgroundColor: primaryColor, foregroundColor: Colors.white, padding: const EdgeInsets.all(16)),
                ),
                const SizedBox(height: 22),
                const Text('THỐNG KÊ HÔM NAY', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _summaryTile('Đã uống', '$takenCount', Icons.check_circle, Colors.green)),
                    const SizedBox(width: 8),
                    Expanded(child: _summaryTile('Bỏ lỡ', '$missedCount', Icons.cancel, Colors.red)),
                    const SizedBox(width: 8),
                    Expanded(child: _summaryTile('Tuân thủ', '$adherenceRate%', Icons.insights, primaryColor)),
                  ],
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: isLoadingHistory ? null : showAdherenceHistory,
                  icon: const Icon(Icons.history),
                  label: Text(isLoadingHistory ? 'ĐANG TẢI...' : 'XEM LỊCH SỬ UỐNG THUỐC'),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Tỷ lệ tuân thủ ở đây được tính trên các liều bạn đã chủ động đánh dấu Đã uống hoặc Bỏ lỡ; ứng dụng không tự xác minh việc uống thuốc thực tế.',
                  style: TextStyle(color: Colors.grey, fontSize: 11),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
              ],
            ),
    );
  }

  Widget _summaryTile(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 7),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 3),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }
}


// ======================================================
// HỒ SƠ CÁ NHÂN
// ======================================================

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final fullNameController = TextEditingController();
  final phoneController = TextEditingController();
  final allergiesController = TextEditingController();
  final healthNotesController = TextEditingController();

  String gender = '';
  DateTime? birthDate;

  bool isLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  @override
  void dispose() {
    fullNameController.dispose();
    phoneController.dispose();
    allergiesController.dispose();
    healthNotesController.dispose();
    super.dispose();
  }

  // TÍNH TUỔI TỪ NGÀY SINH
  int? get age {
    if (birthDate == null) return null;

    final now = DateTime.now();
    int result = now.year - birthDate!.year;

    if (now.month < birthDate!.month ||
        (now.month == birthDate!.month &&
            now.day < birthDate!.day)) {
      result--;
    }

    return result;
  }

  // ĐỊNH DẠNG NGÀY SINH
  String get formattedBirthDate {
    if (birthDate == null) return 'Chưa chọn ngày sinh';

    return '${birthDate!.day.toString().padLeft(2, '0')}/'
        '${birthDate!.month.toString().padLeft(2, '0')}/'
        '${birthDate!.year}';
  }

  // ĐỌC HỒ SƠ TỪ SQLITE
  Future<void> loadProfile() async {
    try {
      final profile =
          await DatabaseHelper.instance.getUserProfile();

      if (profile != null) {
        fullNameController.text =
            profile['full_name']?.toString() ?? '';

        phoneController.text =
            profile['phone']?.toString() ?? '';

        allergiesController.text =
            profile['allergies']?.toString() ?? '';

        healthNotesController.text =
            profile['health_notes']?.toString() ?? '';

        gender = profile['gender']?.toString() ?? '';

        final savedDate =
            profile['birth_date']?.toString() ?? '';

        if (savedDate.isNotEmpty) {
          birthDate = DateTime.tryParse(savedDate);
        }
      }

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Không thể tải hồ sơ: $e'),
        ),
      );
    }
  }

  // CHỌN NGÀY SINH
  Future<void> chooseBirthDate() async {
    final now = DateTime.now();

    final selected = await showDatePicker(
      context: context,
      initialDate: birthDate ?? DateTime(now.year - 18),
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Chọn ngày sinh',
      cancelText: 'Hủy',
      confirmText: 'Xác nhận',
    );

    if (selected != null) {
      setState(() {
        birthDate = selected;
      });
    }
  }

  // LƯU HỒ SƠ
  Future<void> saveProfile() async {
    if (fullNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập họ và tên.'),
        ),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final dateString = birthDate == null
          ? ''
          : '${birthDate!.year.toString().padLeft(4, '0')}-'
              '${birthDate!.month.toString().padLeft(2, '0')}-'
              '${birthDate!.day.toString().padLeft(2, '0')}';

      await DatabaseHelper.instance.saveUserProfile(
        fullName: fullNameController.text.trim(),
        birthDate: dateString,
        gender: gender,
        phone: phoneController.text.trim(),
        allergies: allergiesController.text.trim(),
        healthNotes: healthNotesController.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã lưu hồ sơ cá nhân thành công!'),
          backgroundColor: primaryColor,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Không thể lưu hồ sơ: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  // Ô NHẬP THÔNG TIN
  Widget buildInput({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    String? hint,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, color: primaryColor),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide(
              color: Colors.grey.shade200,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(
              color: primaryColor,
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget buildSectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14, top: 8),
      child: Row(
        children: [
          Icon(icon, color: primaryColor),
          const SizedBox(width: 9),
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: primaryColor,
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // THẺ GIỚI THIỆU
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF159E91),
                  Color(0xFF48BBA9),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 43,
                  backgroundColor: Colors.white,
                  child: Icon(
                    Icons.person,
                    size: 48,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(height: 13),
                Text(
                  fullNameController.text.trim().isEmpty
                      ? 'Người dùng Smart Prescription'
                      : fullNameController.text.trim(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  age == null ? 'Hồ sơ sức khỏe cá nhân' : '$age tuổi',
                  style: const TextStyle(
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),

          // THÔNG TIN CÁ NHÂN
          buildSectionTitle(
            'Thông tin cá nhân',
            Icons.person_outline,
          ),

          buildInput(
            label: 'Họ và tên',
            controller: fullNameController,
            icon: Icons.badge_outlined,
            hint: 'Nhập họ và tên',
          ),

          // NGÀY SINH
          Padding(
            padding: const EdgeInsets.only(bottom: 15),
            child: InkWell(
              onTap: chooseBirthDate,
              borderRadius: BorderRadius.circular(13),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Ngày sinh',
                  prefixIcon: const Icon(
                    Icons.calendar_month,
                    color: primaryColor,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide(
                      color: Colors.grey.shade200,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(formattedBirthDate),
                    const Icon(
                      Icons.edit_calendar,
                      color: primaryColor,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // GIỚI TÍNH
          Padding(
            padding: const EdgeInsets.only(bottom: 15),
            child: DropdownButtonFormField<String>(
              value: gender.isEmpty ? null : gender,
              decoration: InputDecoration(
                labelText: 'Giới tính',
                prefixIcon: const Icon(
                  Icons.wc,
                  color: primaryColor,
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Nam',
                  child: Text('Nam'),
                ),
                DropdownMenuItem(
                  value: 'Nữ',
                  child: Text('Nữ'),
                ),
                DropdownMenuItem(
                  value: 'Khác',
                  child: Text('Khác'),
                ),
              ],
              onChanged: (value) {
                setState(() {
                  gender = value ?? '';
                });
              },
            ),
          ),

          buildInput(
            label: 'Số điện thoại',
            controller: phoneController,
            icon: Icons.phone_outlined,
            hint: 'Nhập số điện thoại',
          ),

          const SizedBox(height: 10),

          // THÔNG TIN SỨC KHỎE
          buildSectionTitle(
            'Thông tin sức khỏe',
            Icons.health_and_safety_outlined,
          ),

          buildInput(
            label: 'Dị ứng thuốc',
            controller: allergiesController,
            icon: Icons.warning_amber_outlined,
            hint: 'Ví dụ: Dị ứng Penicillin...',
            maxLines: 3,
          ),

          buildInput(
            label: 'Lưu ý sức khỏe',
            controller: healthNotesController,
            icon: Icons.notes,
            hint: 'Các thông tin sức khỏe cần lưu ý...',
            maxLines: 4,
          ),

          const SizedBox(height: 10),

          // NÚT LƯU
          SizedBox(
            height: 53,
            child: ElevatedButton.icon(
              onPressed: isSaving ? null : saveProfile,
              icon: isSaving
                  ? const SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                isSaving ? 'ĐANG LƯU...' : 'LƯU HỒ SƠ CÁ NHÂN',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          const Text(
            'Thông tin sức khỏe được lưu trên thiết bị. '
            'Hãy kiểm tra kỹ thông tin dị ứng và lưu ý sức khỏe '
            'trước khi sử dụng ứng dụng.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 25),
        ],
      ),
    );
  }
}


// ======================================================
// MÀN HÌNH CHỨC NĂNG ĐANG PHÁT TRIỂN
// ======================================================

class EmptyFeaturePage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const EmptyFeaturePage({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 48,
              backgroundColor: const Color(0xFFDDF3EF),
              child: Icon(
                icon,
                size: 48,
                color: primaryColor,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.grey,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


// ======================================================
// SAO LƯU, KHÔI PHỤC VÀ XÓA DỮ LIỆU
// ======================================================

class DataSettingsPage extends StatefulWidget {
  const DataSettingsPage({super.key});

  @override
  State<DataSettingsPage> createState() => _DataSettingsPageState();
}

class _DataSettingsPageState extends State<DataSettingsPage> {
  bool isProcessing = false;

  void showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : primaryColor,
      ),
    );
  }

  Future<void> backupData() async {
    setState(() => isProcessing = true);
    try {
      final data = await DatabaseHelper.instance.exportAllData();
      final jsonString = const JsonEncoder.withIndent('  ').convert(data);
      final bytes = Uint8List.fromList(utf8.encode(jsonString));

      final savedPath = await FilePicker.saveFile(
        dialogTitle: 'Lưu bản sao lưu dữ liệu',
        fileName: 'smart_prescription_backup_${DateTime.now().millisecondsSinceEpoch}.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: bytes,
      );

      if (!mounted) return;
      if (savedPath == null) {
        showMessage('Bạn đã hủy sao lưu.');
      } else {
        showMessage('Sao lưu dữ liệu thành công!');
      }
    } catch (e) {
      showMessage('Không thể sao lưu: $e', isError: true);
    } finally {
      if (mounted) setState(() => isProcessing = false);
    }
  }

  Future<void> restoreData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xác nhận khôi phục'),
        content: const Text(
          'Dữ liệu hiện tại sẽ bị thay thế bằng dữ liệu trong file sao lưu. '
          'Bạn nên sao lưu dữ liệu hiện tại trước khi tiếp tục.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Tiếp tục'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => isProcessing = true);
    try {
      final selectedFile = await FilePicker.pickFile(
        dialogTitle: 'Chọn file sao lưu JSON',
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (selectedFile == null) {
        if (mounted) showMessage('Bạn chưa chọn file.');
        return;
      }

      final bytes = await selectedFile.readAsBytes();
      if (bytes.isEmpty) {
        throw Exception('Không đọc được nội dung file.');
      }

      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map<String, dynamic>) {
        throw Exception('File JSON không đúng định dạng.');
      }

      await DatabaseHelper.instance.restoreAllData(decoded);
      await NotificationService.instance.cancelAllReminders();

      final reminders = await DatabaseHelper.instance.getReminders();
      for (final reminder in reminders) {
        if ((reminder['enabled'] as int? ?? 0) == 1) {
          await NotificationService.instance.scheduleDailyReminder(
            id: reminder['id'] as int,
            medicineName: reminder['medicine_name'].toString(),
            hour: reminder['hour'] as int,
            minute: reminder['minute'] as int,
          );
        }
      }

      if (!mounted) return;
      showMessage('Khôi phục dữ liệu thành công!');
    } catch (e) {
      showMessage('Không thể khôi phục dữ liệu: $e', isError: true);
    } finally {
      if (mounted) setState(() => isProcessing = false);
    }
  }

  Future<void> clearData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa toàn bộ dữ liệu?', style: TextStyle(color: Colors.red)),
        content: const Text(
          'Toàn bộ đơn thuốc, thuốc, lịch nhắc, lịch sử uống thuốc và hồ sơ cá nhân '
          'sẽ bị xóa vĩnh viễn khỏi thiết bị. Bạn nên sao lưu trước khi thực hiện.\n\n'
          'Bạn có chắc chắn muốn tiếp tục không?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Không'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa tất cả'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final secondConfirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Bạn chắc chắn chứ?'),
        content: const Text(
          'Thao tác này không thể hoàn tác nếu bạn chưa có bản sao lưu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Quay lại'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xác nhận xóa'),
          ),
        ],
      ),
    );
    if (secondConfirmed != true) return;

    setState(() => isProcessing = true);
    try {
      await NotificationService.instance.cancelAllReminders();
      await DatabaseHelper.instance.clearAllData();
      if (!mounted) return;
      showMessage('Đã xóa toàn bộ dữ liệu thành công.');
    } catch (e) {
      showMessage('Không thể xóa dữ liệu: $e', isError: true);
    } finally {
      if (mounted) setState(() => isProcessing = false);
    }
  }

  Widget buildActionCard({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      color: Colors.white,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 14),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.13),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(description),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: isProcessing ? null : onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('Cài đặt và bảo mật', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF159E91), Color(0xFF48BBA9)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.security, color: Colors.white, size: 36),
                    SizedBox(height: 12),
                    Text(
                      'Bảo vệ dữ liệu sức khỏe',
                      style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 6),
                    Text('Sao lưu và khôi phục dữ liệu của bạn an toàn.', style: TextStyle(color: Colors.white)),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              const Text('QUẢN LÝ DỮ LIỆU', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 13)),
              const SizedBox(height: 12),
              buildActionCard(
                icon: Icons.cloud_download_outlined,
                title: 'Sao lưu dữ liệu',
                description: 'Xuất đơn thuốc, thuốc, lịch nhắc, lịch sử và hồ sơ thành file JSON.',
                color: primaryColor,
                onTap: backupData,
              ),
              buildActionCard(
                icon: Icons.restore,
                title: 'Khôi phục dữ liệu',
                description: 'Chọn file JSON đã sao lưu để khôi phục dữ liệu.',
                color: Colors.blue,
                onTap: restoreData,
              ),
              const SizedBox(height: 15),
              const Text('VÙNG NGUY HIỂM', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 13)),
              const SizedBox(height: 12),
              buildActionCard(
                icon: Icons.delete_forever_outlined,
                title: 'Xóa toàn bộ dữ liệu',
                description: 'Xóa tất cả đơn thuốc, lịch nhắc, lịch sử và hồ sơ cá nhân.',
                color: Colors.red,
                onTap: clearData,
              ),
              const SizedBox(height: 15),
              const Text(
                'Lưu ý: File sao lưu JSON có chứa thông tin sức khỏe cá nhân. Hãy lưu file ở nơi an toàn và không chia sẻ cho người khác.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 12, height: 1.5),
              ),
            ],
          ),
          if (isProcessing)
            Container(
              color: Colors.black.withValues(alpha: 0.25),
              child: const Center(child: CircularProgressIndicator(color: primaryColor)),
            ),
        ],
      ),
    );
  }
}

