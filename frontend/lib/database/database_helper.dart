
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('smart_prescription.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final pathName = join(dbPath, fileName);

    return openDatabase(
      pathName,
      version: 4,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  // TẠO DATABASE MỚI
  Future<void> _createDB(Database db, int version) async {
    await _createPrescriptionTables(db);
    await _createReminderTable(db);
    await _createAdherenceTable(db);
    await _createProfileTable(db);
  }

  // BẢNG ĐƠN THUỐC VÀ THUỐC
  Future<void> _createPrescriptionTables(Database db) async {
    await db.execute('''
      CREATE TABLE prescriptions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_name TEXT,
        hospital TEXT,
        diagnosis TEXT,
        general_notes TEXT,
        created_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE medicines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        prescription_id INTEGER,
        name TEXT,
        strength TEXT,
        dosage TEXT,
        frequency TEXT,
        time TEXT,
        duration TEXT,
        note TEXT,
        FOREIGN KEY (prescription_id)
          REFERENCES prescriptions(id)
          ON DELETE CASCADE
      )
    ''');
  }

  // BẢNG LỊCH NHẮC THUỐC
  Future<void> _createReminderTable(Database db) async {
    await db.execute('''
      CREATE TABLE reminders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        prescription_id INTEGER,
        medicine_name TEXT NOT NULL,
        hour INTEGER NOT NULL,
        minute INTEGER NOT NULL,
        enabled INTEGER NOT NULL DEFAULT 1,
        created_at TEXT,
        FOREIGN KEY (prescription_id)
          REFERENCES prescriptions(id)
          ON DELETE CASCADE
      )
    ''');
  }

  // BẢNG THEO DÕI UỐNG THUỐC
  Future<void> _createAdherenceTable(Database db) async {
    await db.execute('''
      CREATE TABLE adherence_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        reminder_id INTEGER,
        medicine_name TEXT NOT NULL,
        scheduled_date TEXT NOT NULL,
        scheduled_hour INTEGER NOT NULL,
        scheduled_minute INTEGER NOT NULL,
        status TEXT NOT NULL
          CHECK(status IN ('taken', 'missed')),
        recorded_at TEXT NOT NULL,
        FOREIGN KEY (reminder_id)
          REFERENCES reminders(id)
          ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_adherence_date
      ON adherence_logs(scheduled_date)
    ''');
  }

  // BẢNG HỒ SƠ CÁ NHÂN
  Future<void> _createProfileTable(Database db) async {
    await db.execute('''
      CREATE TABLE user_profile (
        id INTEGER PRIMARY KEY,
        full_name TEXT NOT NULL DEFAULT '',
        birth_date TEXT NOT NULL DEFAULT '',
        gender TEXT NOT NULL DEFAULT '',
        phone TEXT NOT NULL DEFAULT '',
        allergies TEXT NOT NULL DEFAULT '',
        health_notes TEXT NOT NULL DEFAULT '',
        updated_at TEXT
      )
    ''');
  }

  // NÂNG CẤP DATABASE, GIỮ DỮ LIỆU CŨ
  Future<void> _upgradeDB(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _createReminderTable(db);
    }

    if (oldVersion < 3) {
      await _createAdherenceTable(db);
    }

    if (oldVersion < 4) {
      await _createProfileTable(db);
    }
  }

  // LƯU ĐƠN THUỐC
  Future<int> savePrescription(
    Map<String, dynamic> prescription,
  ) async {
    final db = await database;

    return db.transaction((txn) async {
      final prescriptionId = await txn.insert(
        'prescriptions',
        {
          'patient_name': prescription['patient_name'] ?? '',
          'hospital': prescription['hospital'] ?? '',
          'diagnosis': prescription['diagnosis'] ?? '',
          'general_notes': prescription['general_notes'] ?? '',
          'created_at': DateTime.now().toIso8601String(),
        },
      );

      final medicines = prescription['medicines'];

      if (medicines is List) {
        for (final medicine in medicines) {
          if (medicine is! Map) continue;

          await txn.insert(
            'medicines',
            {
              'prescription_id': prescriptionId,
              'name': medicine['name'] ?? '',
              'strength': medicine['strength'] ?? '',
              'dosage': medicine['dosage'] ?? '',
              'frequency': medicine['frequency'] ?? '',
              'time': medicine['time'] ?? '',
              'duration': medicine['duration'] ?? '',
              'note': medicine['note'] ?? '',
            },
          );
        }
      }

      return prescriptionId;
    });
  }

  // LẤY DANH SÁCH ĐƠN THUỐC
  Future<List<Map<String, dynamic>>> getPrescriptions() async {
    final db = await database;

    final prescriptions = await db.query(
      'prescriptions',
      orderBy: 'id DESC',
    );

    final List<Map<String, dynamic>> result = [];

    for (final prescription in prescriptions) {
      final medicines = await db.query(
        'medicines',
        where: 'prescription_id = ?',
        whereArgs: [prescription['id']],
      );

      result.add({
        ...prescription,
        'medicines': medicines,
      });
    }

    return result;
  }

  // XÓA ĐƠN THUỐC
  Future<void> deletePrescription(int id) async {
    final db = await database;

    await db.delete(
      'medicines',
      where: 'prescription_id = ?',
      whereArgs: [id],
    );

    await db.delete(
      'prescriptions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // LƯU LỊCH NHẮC THUỐC
  Future<int> saveReminder({
    int? prescriptionId,
    required String medicineName,
    required int hour,
    required int minute,
  }) async {
    final db = await database;

    return db.insert(
      'reminders',
      {
        'prescription_id': prescriptionId,
        'medicine_name': medicineName,
        'hour': hour,
        'minute': minute,
        'enabled': 1,
        'created_at': DateTime.now().toIso8601String(),
      },
    );
  }

  // LẤY DANH SÁCH LỊCH NHẮC
  Future<List<Map<String, dynamic>>> getReminders() async {
    final db = await database;

    return db.query(
      'reminders',
      orderBy: 'hour ASC, minute ASC',
    );
  }

  // BẬT / TẮT LỊCH NHẮC
  Future<void> updateReminderStatus(
    int id,
    bool enabled,
  ) async {
    final db = await database;

    await db.update(
      'reminders',
      {
        'enabled': enabled ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // XÓA LỊCH NHẮC
  Future<void> deleteReminder(int id) async {
    final db = await database;

    await db.delete(
      'reminders',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // GHI NHẬN ĐÃ UỐNG HOẶC BỎ LỠ
  Future<void> recordAdherence({
    required int reminderId,
    required String medicineName,
    required String scheduledDate,
    required int scheduledHour,
    required int scheduledMinute,
    required String status,
  }) async {
    if (status != 'taken' && status != 'missed') {
      throw ArgumentError.value(
        status,
        'status',
        'Must be taken or missed',
      );
    }

    final db = await database;

    await db.transaction((txn) async {
      final existing = await txn.query(
        'adherence_logs',
        where: 'reminder_id = ? AND scheduled_date = ?',
        whereArgs: [reminderId, scheduledDate],
        limit: 1,
      );

      final values = {
        'reminder_id': reminderId,
        'medicine_name': medicineName,
        'scheduled_date': scheduledDate,
        'scheduled_hour': scheduledHour,
        'scheduled_minute': scheduledMinute,
        'status': status,
        'recorded_at': DateTime.now().toIso8601String(),
      };

      if (existing.isEmpty) {
        await txn.insert('adherence_logs', values);
      } else {
        await txn.update(
          'adherence_logs',
          values,
          where: 'id = ?',
          whereArgs: [existing.first['id']],
        );
      }
    });
  }

  // LẤY LỊCH SỬ THEO NGÀY
  Future<List<Map<String, dynamic>>> getAdherenceForDate(
    String date,
  ) async {
    final db = await database;

    return db.query(
      'adherence_logs',
      where: 'scheduled_date = ?',
      whereArgs: [date],
      orderBy: 'scheduled_hour ASC, scheduled_minute ASC',
    );
  }

  // LẤY TOÀN BỘ LỊCH SỬ GẦN ĐÂY
  Future<List<Map<String, dynamic>>> getAdherenceHistory({
    int limit = 50,
  }) async {
    final db = await database;

    return db.query(
      'adherence_logs',
      orderBy:
          'scheduled_date DESC, scheduled_hour DESC, scheduled_minute DESC',
      limit: limit,
    );
  }

  // ==========================================
  // HỒ SƠ CÁ NHÂN
  // ==========================================

  // LẤY HỒ SƠ
  Future<Map<String, dynamic>?> getUserProfile() async {
    final db = await database;

    final result = await db.query(
      'user_profile',
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return result.first;
  }

  // LƯU HOẶC CẬP NHẬT HỒ SƠ
  Future<void> saveUserProfile({
    required String fullName,
    required String birthDate,
    required String gender,
    required String phone,
    required String allergies,
    required String healthNotes,
  }) async {
    final db = await database;

    await db.insert(
      'user_profile',
      {
        'id': 1,
        'full_name': fullName,
        'birth_date': birthDate,
        'gender': gender,
        'phone': phone,
        'allergies': allergies,
        'health_notes': healthNotes,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // XÓA THÔNG TIN HỒ SƠ
  Future<void> deleteUserProfile() async {
    final db = await database;

    await db.delete(
      'user_profile',
      where: 'id = ?',
      whereArgs: [1],
    );
  }

  // ==========================================
  // SAO LƯU TOÀN BỘ DỮ LIỆU
  // ==========================================

  Future<Map<String, dynamic>> exportAllData() async {
    final db = await database;

    return {
      'app_name': 'Smart Prescription AI',
      'backup_version': 1,
      'backup_date': DateTime.now().toIso8601String(),
      'prescriptions': await db.query('prescriptions'),
      'medicines': await db.query('medicines'),
      'reminders': await db.query('reminders'),
      'adherence_logs': await db.query('adherence_logs'),
      'user_profile': await db.query('user_profile'),
    };
  }

  // ==========================================
  // KIỂM TRA VÀ KHÔI PHỤC DỮ LIỆU
  // ==========================================

  Future<void> restoreAllData(Map<String, dynamic> backup) async {
    // Kiểm tra file sao lưu trước khi thay đổi database.
    if (backup['app_name'] != 'Smart Prescription AI' ||
        backup['backup_version'] != 1) {
      throw Exception('File sao lưu không đúng định dạng ứng dụng.');
    }

    final requiredKeys = [
      'prescriptions',
      'medicines',
      'reminders',
      'adherence_logs',
      'user_profile',
    ];

    for (final key in requiredKeys) {
      if (backup[key] is! List) {
        throw Exception('Dữ liệu "$key" không hợp lệ.');
      }
    }

    List<Map<String, dynamic>> readRows(String key) {
      final raw = backup[key] as List;

      return raw.map((item) {
        if (item is! Map) {
          throw Exception('Một bản ghi trong "$key" không hợp lệ.');
        }
        return Map<String, dynamic>.from(item);
      }).toList();
    }

    final prescriptions = readRows('prescriptions');
    final medicines = readRows('medicines');
    final reminders = readRows('reminders');
    final adherenceLogs = readRows('adherence_logs');
    final profiles = readRows('user_profile');

    // Kiểm tra các ID và dữ liệu quan trọng.
    for (final row in prescriptions) {
      if (row['id'] is! int) {
        throw Exception('ID đơn thuốc không hợp lệ.');
      }
    }

    for (final row in medicines) {
      if (row['prescription_id'] is! int) {
        throw Exception('Liên kết thuốc với đơn thuốc không hợp lệ.');
      }
    }

    for (final row in reminders) {
      if (row['id'] is! int ||
          row['medicine_name'] == null ||
          row['hour'] is! int ||
          row['minute'] is! int) {
        throw Exception('Thông tin lịch nhắc không hợp lệ.');
      }
    }

    for (final row in adherenceLogs) {
      if (row['medicine_name'] == null ||
          row['scheduled_date'] == null ||
          row['scheduled_hour'] is! int ||
          row['scheduled_minute'] is! int ||
          !['taken', 'missed'].contains(row['status'])) {
        throw Exception('Lịch sử uống thuốc không hợp lệ.');
      }
    }

    for (final row in profiles) {
      if (row['id'] != 1) {
        throw Exception('Thông tin hồ sơ không hợp lệ.');
      }
    }

    final prescriptionIds =
        prescriptions.map((row) => row['id']).toSet();

    final reminderIds =
        reminders.map((row) => row['id']).toSet();

    for (final row in medicines) {
      if (!prescriptionIds.contains(row['prescription_id'])) {
        throw Exception('File sao lưu có thuốc không thuộc đơn thuốc nào.');
      }
    }

    for (final row in reminders) {
      final prescriptionId = row['prescription_id'];
      if (prescriptionId != null &&
          !prescriptionIds.contains(prescriptionId)) {
        throw Exception('Lịch nhắc liên kết với đơn thuốc không tồn tại.');
      }
    }

    for (final row in adherenceLogs) {
      final reminderId = row['reminder_id'];
      if (reminderId != null &&
          !reminderIds.contains(reminderId)) {
        throw Exception('Lịch sử liên kết với lịch nhắc không tồn tại.');
      }
    }

    final db = await database;

    // Chỉ thay dữ liệu sau khi toàn bộ file đã vượt qua kiểm tra.
    await db.transaction((txn) async {
      await txn.delete('adherence_logs');
      await txn.delete('reminders');
      await txn.delete('medicines');
      await txn.delete('prescriptions');
      await txn.delete('user_profile');

      for (final row in prescriptions) {
        await txn.insert('prescriptions', row);
      }

      for (final row in medicines) {
        await txn.insert('medicines', row);
      }

      for (final row in reminders) {
        await txn.insert('reminders', row);
      }

      for (final row in adherenceLogs) {
        await txn.insert('adherence_logs', row);
      }

      for (final row in profiles) {
        await txn.insert('user_profile', row);
      }
    });
  }

  // ==========================================
  // XÓA TOÀN BỘ DỮ LIỆU
  // ==========================================

  Future<void> clearAllData() async {
    final db = await database;

    await db.transaction((txn) async {
      await txn.delete('adherence_logs');
      await txn.delete('reminders');
      await txn.delete('medicines');
      await txn.delete('prescriptions');
      await txn.delete('user_profile');
    });
  }

}

