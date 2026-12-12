import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notifications.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DoItApp());
}

class DoItApp extends StatelessWidget {
  const DoItApp({super.key});

  static const Color accent = Color(0xFFFFFFFF);
  static const Color background = Color(0xFF000000);
  static const Color surface = Color(0xFF141414);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'DoIt',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          brightness: Brightness.dark,
          dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: accent.withAlpha(45)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: accent, width: 1.5),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Colors.black,
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: accent,
          foregroundColor: Colors.black,
        ),
      ),
      home: const _AppEntry(),
    );
  }
}

class _AppEntry extends StatefulWidget {
  const _AppEntry();

  @override
  State<_AppEntry> createState() => _AppEntryState();
}

class _AppEntryState extends State<_AppEntry> {
  static const _emailKey = 'doit_user_email';
  static const _nameKey = 'doit_user_name';

  UserProfile? _user;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _restoreUser();
  }

  Future<void> _restoreUser() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_emailKey);
    final name = prefs.getString(_nameKey) ?? '';
    if (!mounted) return;
    setState(() {
      if (email != null && email.isNotEmpty) {
        _user = UserProfile(email: email, name: name);
      }
      _loading = false;
    });
  }

  Future<void> _signIn(UserProfile user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_emailKey, user.email);
    await prefs.setString(_nameKey, user.name);
    if (!mounted) return;
    setState(() => _user = user);
  }

  Future<void> _signOut() async {
    await Reminders.instance.sync(const []);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_emailKey);
    await prefs.remove(_nameKey);
    if (!mounted) return;
    setState(() => _user = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: DoItApp.accent),
        ),
      );
    }
    final user = _user;
    return user == null
        ? LoginPage(onSubmit: _signIn)
        : HomePage(
            key: ValueKey(user.email),
            user: user,
            onLogout: _signOut,
          );
  }
}

class UserProfile {
  const UserProfile({required this.email, this.name = ''});

  final String email;
  final String name;

  String get displayName {
    final trimmedName = name.trim();
    return trimmedName.isNotEmpty ? trimmedName : email.split('@').first;
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.onSubmit});

  final ValueChanged<UserProfile> onSubmit;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final email = _emailController.text.trim().toLowerCase();
    final validEmail =
        RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);

    if (!validEmail) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }

    widget.onSubmit(
      UserProfile(email: email, name: _nameController.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DoIt.',
                    style: TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Sign in to DoIt',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Enter your email to get started.',
                    style: TextStyle(color: Colors.white60),
                  ),
                  const SizedBox(height: 28),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    textDirection: TextDirection.ltr,
                    autocorrect: false,
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                    decoration: InputDecoration(
                      hintText: 'Email address',
                      errorText: _error,
                      prefixIcon: const Icon(Icons.email_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _nameController,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    decoration: const InputDecoration(
                      hintText: 'Name or username (optional)',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _submit,
                      child: const Text(
                        'Continue',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Task {
  Task({
    required this.title,
    required this.category,
    this.date,
    this.time,
    this.completed = false,
    this.recurrence = 'none',
    this.recurrenceDay,
    this.nextOccurrenceCreated = false,
  });

  String title;
  String category;
  String? date;
  String? time;
  bool completed;
  String recurrence;
  int? recurrenceDay;
  bool nextOccurrenceCreated;

  Map<String, dynamic> toJson() => {
        'title': title,
        'category': category,
        'date': date,
        'time': time,
        'completed': completed,
        'recurrence': recurrence,
        'recurrenceDay': recurrenceDay,
        'nextOccurrenceCreated': nextOccurrenceCreated,
      };

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        title: json['title'] as String? ?? '',
        category: json['category'] as String? ?? 'personal',
        date: json['date'] as String?,
        time: json['time'] as String?,
        completed: json['completed'] as bool? ?? false,
        recurrence: json['recurrence'] as String? ?? 'none',
        recurrenceDay: json['recurrenceDay'] as int?,
        nextOccurrenceCreated:
            json['nextOccurrenceCreated'] as bool? ?? false,
      );
}

String dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

String timeKey(int hour, int minute) =>
    '${hour.toString().padLeft(2, '0')}:'
    '${minute.toString().padLeft(2, '0')}';

String formatDate(DateTime date) {
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${weekdays[date.weekday - 1]}, '
      '${months[date.month - 1]} ${date.day}, ${date.year}';
}

DateTime nextRecurringDate(
  DateTime date,
  String recurrence, [
  int? anchorDay,
]) {
  switch (recurrence) {
    case 'daily':
      return DateTime(date.year, date.month, date.day + 1);
    case 'weekly':
      return DateTime(date.year, date.month, date.day + 7);
    case 'monthly':
      return _addMonthsClamped(date, 1, anchorDay);
    case 'quarterly':
      return _addMonthsClamped(date, 3, anchorDay);
    case 'semiannual':
      return _addMonthsClamped(date, 6, anchorDay);
    case 'yearly':
      return _addMonthsClamped(date, 12, anchorDay);
    default:
      return date;
  }
}

DateTime _addMonthsClamped(DateTime date, int months, int? anchorDay) {
  final target = DateTime(date.year, date.month + months, 1);
  final lastDay = DateTime(target.year, target.month + 1, 0).day;
  final day = anchorDay ?? date.day;
  return DateTime(
    target.year,
    target.month,
    day > lastDay ? lastDay : day,
  );
}

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.user,
    required this.onLogout,
  });

  final UserProfile user;
  final VoidCallback onLogout;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _categories = ['personal', 'work', 'study'];
  static const _recurrences = [
    'none', 'daily', 'weekly', 'monthly', 'quarterly', 'semiannual', 'yearly',
  ];

  final List<Task> _tasks = [];
  bool _loading = true;
  DateTime _selectedDay = DateTime.now();
  DateTime _now = DateTime.now();
  Timer? _clock;

  String get _tasksKey => 'doit_tasks_v3_${widget.user.email}';
  String get _todayKey => dateKey(_now);
  String get _selectedDayKey => dateKey(_selectedDay);

  List<Task> get _selectedTasks {
    final result = _tasks
        .where((task) => (task.date ?? _todayKey) == _selectedDayKey)
        .toList();
    result.sort((a, b) {
      final aOrder = a.time ?? '99:99';
      final bOrder = b.time ?? '99:99';
      return aOrder.compareTo(bOrder);
    });
    return result;
  }

  int get _completedCount =>
      _selectedTasks.where((task) => task.completed).length;

  double get _progress =>
      _selectedTasks.isEmpty ? 0 : _completedCount / _selectedTasks.length;

  @override
  void initState() {
    super.initState();
    _loadTasks();
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted) return;
      final now = DateTime.now();
      if (dateKey(now) != _todayKey ||
          now.hour != _now.hour ||
          now.minute != _now.minute) {
        setState(() {
          final wasToday = _selectedDayKey == _todayKey;
          _now = now;
          if (wasToday) {
            _selectedDay = DateTime(now.year, now.month, now.day);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_tasksKey);

    if (saved != null) {
      try {
        final decoded = jsonDecode(saved) as List<dynamic>;
        _tasks.addAll(
          decoded.map(
            (item) => Task.fromJson(Map<String, dynamic>.from(item as Map)),
          ),
        );
      } catch (_) {
        _tasks.clear();
      }
    } else {
      _tasks.addAll([
        Task(
          title: 'Study and learn',
          category: 'study',
          time: '09:00',
          completed: true,
        ),
        Task(
          title: 'Practice coding',
          category: 'work',
          time: '11:00',
          completed: true,
        ),
        Task(
          title: 'Read learning materials',
          category: 'study',
          time: '14:00',
        ),
        Task(
          title: 'Plan tomorrow',
          category: 'personal',
          time: '20:00',
        ),
      ]);
    }

    final today = dateKey(DateTime.now());
    for (final task in _tasks) {
      task.date ??= today;
    }
    await _saveTasks();
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _saveTasks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _tasksKey,
      jsonEncode(_tasks.map((task) => task.toJson()).toList()),
    );
    await _syncReminders();
  }

  Future<void> _syncReminders() async {
    final reminders = <Reminder>[
      for (final task in _tasks)
        if (!task.completed && task.date != null && task.time != null)
          Reminder(
            title: task.title,
            body: "It's time for this task.",
            when: DateTime.parse('${task.date} ${task.time}'),
          ),
    ];
    await Reminders.instance.sync(reminders);
  }

  Future<void> _toggleTask(Task task, bool completed) async {
    setState(() {
      task.completed = completed;
      if (completed &&
          task.recurrence != 'none' &&
          !task.nextOccurrenceCreated) {
        final originalDate = DateTime.parse(task.date ?? _todayKey);
        var nextDate = nextRecurringDate(
          originalDate,
          task.recurrence,
          task.recurrenceDay ?? originalDate.day,
        );
        final today = DateTime.now();
        final todayDate = DateTime(today.year, today.month, today.day);
        while (nextDate.isBefore(todayDate)) {
          nextDate = nextRecurringDate(
            nextDate,
            task.recurrence,
            task.recurrenceDay ?? originalDate.day,
          );
        }
        _tasks.add(
          Task(
            title: task.title,
            category: task.category,
            date: dateKey(nextDate),
            time: task.time,
            recurrence: task.recurrence,
            recurrenceDay: task.recurrenceDay ?? originalDate.day,
          ),
        );
        task.nextOccurrenceCreated = true;
      }
    });
    await _saveTasks();
  }

  Future<void> _deleteTask(Task task) async {
    setState(() => _tasks.remove(task));
    await _saveTasks();
  }

  Future<void> _openTaskForm({Task? task, DateTime? initialDate}) async {
    final titleController = TextEditingController(text: task?.title ?? '');
    var category = task?.category ?? 'personal';
    var recurrence = task?.recurrence ?? 'none';
    final today = DateTime.now();
    var selectedDate = task?.date != null
        ? DateTime.parse(task!.date!)
        : DateTime(
            (initialDate ?? today).year,
            (initialDate ?? today).month,
            (initialDate ?? today).day,
          );
    TimeOfDay? selectedTime;
    if (task?.time != null) {
      final parts = task!.time!.split(':');
      selectedTime = TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      );
    }

    final result = await showModalBottomSheet<Task>(
      context: context,
      isScrollControlled: true,
      backgroundColor: DoItApp.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            22, 24, 22, MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task == null ? 'New task' : 'Edit task',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: titleController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Enter task title...',
                  ),
                ),
                const SizedBox(height: 18),
                const Text('Category', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _categories.map((value) {
                    return ChoiceChip(
                      label: Text(_categoryLabel(value)),
                      selected: category == value,
                      onSelected: (_) =>
                          setModalState(() => category = value),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                const Text('Date', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setModalState(() => selectedDate = picked);
                    }
                  },
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(formatDate(selectedDate)),
                ),
                const SizedBox(height: 18),
                const Text('Repeat task',
                    style: TextStyle(color: Colors.white70)),
                DropdownButton<String>(
                  value: recurrence,
                  isExpanded: true,
                  dropdownColor: DoItApp.surface,
                  items: _recurrences.map((value) {
                    return DropdownMenuItem(
                      value: value,
                      child: Text(_recurrenceLabel(value)),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setModalState(() => recurrence = value);
                    }
                  },
                ),
                const SizedBox(height: 18),
                const Text('Time', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.access_time),
                      label: Text(
                        selectedTime == null
                            ? 'Select time'
                            : timeKey(
                                selectedTime!.hour, selectedTime!.minute),
                      ),
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: selectedTime ?? TimeOfDay.now(),
                          builder: (context, child) => MediaQuery(
                            data: MediaQuery.of(context).copyWith(
                              alwaysUse24HourFormat: true,
                            ),
                            child: child!,
                          ),
                        );
                        if (picked != null) {
                          setModalState(() => selectedTime = picked);
                        }
                      },
                    ),
                    if (selectedTime != null)
                      IconButton(
                        tooltip: 'Clear time',
                        onPressed: () =>
                            setModalState(() => selectedTime = null),
                        icon: const Icon(Icons.close),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      final title = titleController.text.trim();
                      if (title.isEmpty) return;
                      Navigator.pop(
                        sheetContext,
                        Task(
                          title: title,
                          category: category,
                          date: dateKey(selectedDate),
                          time: selectedTime == null
                              ? null
                              : timeKey(
                                  selectedTime!.hour, selectedTime!.minute),
                          recurrence: recurrence,
                          recurrenceDay: selectedDate.day,
                        ),
                      );
                    },
                    child: Text(task == null ? 'Add task' : 'Save changes'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    titleController.dispose();
    if (result == null) return;

    setState(() {
      if (task == null) {
        _tasks.add(result);
      } else {
        task
          ..title = result.title
          ..category = result.category
          ..date = result.date
          ..time = result.time
          ..recurrence = result.recurrence
          ..recurrenceDay = result.recurrenceDay
          ..nextOccurrenceCreated = false;
      }
    });
    await _saveTasks();
  }

  String _categoryLabel(String category) {
    switch (category) {
      case 'work':
        return 'Work';
      case 'study':
        return 'Study';
      default:
        return 'Personal';
    }
  }

  String _recurrenceLabel(String recurrence) {
    switch (recurrence) {
      case 'daily':
        return 'Daily';
      case 'weekly':
        return 'Weekly';
      case 'monthly':
        return 'Monthly';
      case 'quarterly':
        return 'Every 3 months';
      case 'semiannual':
        return 'Every 6 months';
      case 'yearly':
        return 'Yearly';
      default:
        return 'No repeat';
    }
  }

  Future<void> _pickSelectedDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDay,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _selectedDay = picked);
  }

  void _moveSelectedDay(int days) {
    setState(() {
      _selectedDay = _selectedDay.add(Duration(days: days));
    });
  }

  Widget _taskCard(Task task) {
    return Container(
      key: ValueKey(task),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: DoItApp.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Checkbox(
            value: task.completed,
            onChanged: (value) {
              if (value != null) _toggleTask(task, value);
            },
            activeColor: Colors.white,
            checkColor: Colors.black,
          ),
          Expanded(
            child: InkWell(
              onTap: () => _openTaskForm(task: task),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration: task.completed
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                        color: task.completed
                            ? Colors.white38
                            : Colors.white,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${_categoryLabel(task.category)}'
                      '${task.time == null ? '' : ' • ${task.time}'}'
                      '${task.recurrence == 'none' ? '' : ' • ${_recurrenceLabel(task.recurrence)}'}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.white54,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Delete task',
            onPressed: () => _deleteTask(task),
            icon: const Icon(Icons.delete_outline, color: Colors.white54),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasksForDay = _selectedTasks;
    return Scaffold(
      appBar: AppBar(
        title: const Text('DoIt'),
        backgroundColor: Colors.black,
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openTaskForm(initialDate: _selectedDay),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: DoItApp.accent),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
                children: [
                  Text(
                    'Hello, ${widget.user.displayName}!',
                    style: const TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'What are you going to do today?',
                    style: TextStyle(color: Colors.white60),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${formatDate(_now)}  •  ${timeKey(_now.hour, _now.minute)}',
                    style: const TextStyle(
                      color: DoItApp.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: DoItApp.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Previous day',
                          onPressed: () => _moveSelectedDay(-1),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: _pickSelectedDay,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                formatDate(_selectedDay),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Next day',
                          onPressed: () => _moveSelectedDay(1),
                          icon: const Icon(Icons.chevron_right),
                        ),
                        IconButton(
                          tooltip: 'Today',
                          onPressed: () {
                            final now = DateTime.now();
                            setState(() {
                              _selectedDay =
                                  DateTime(now.year, now.month, now.day);
                            });
                          },
                          icon: const Icon(Icons.today_outlined),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          Color(0xFF2E2E2E),
                          Color(0xFF1F1F1F),
                          Color(0xFF141414),
                        ],
                      ),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                formatDate(_selectedDay),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                '$_completedCount of ${tasksForDay.length} tasks completed',
                                style: const TextStyle(color: Colors.white70),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                tasksForDay.isEmpty
                                    ? 'Add a task for this day.'
                                    : _completedCount == tasksForDay.length
                                        ? 'Great job! All tasks are complete.'
                                        : _completedCount == 0
                                            ? 'Start with one small task.'
                                            : 'Keep going. You are making progress.',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        SizedBox(
                          width: 82,
                          height: 82,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CircularProgressIndicator(
                                value: _progress,
                                strokeWidth: 8,
                                backgroundColor: Colors.white12,
                                valueColor:
                                    const AlwaysStoppedAnimation(Colors.white),
                              ),
                              Center(
                                child: Text(
                                  '${(_progress * 100).round()}%',
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        formatDate(_selectedDay),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${tasksForDay.length} tasks',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (tasksForDay.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: DoItApp.surface,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.task_alt, size: 42),
                          SizedBox(height: 12),
                          Text(
                            'No tasks for this date.',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    )
                  else
                    ...tasksForDay.map(_taskCard),
                  const SizedBox(height: 24),
                  const Center(
                    child: Text(
                      'One small step, one big achievement.',
                      style: TextStyle(color: Colors.white38, fontSize: 12),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
