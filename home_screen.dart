import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/task_model.dart';
import '../providers/auth_provider.dart';
import '../providers/task_provider.dart';
import '../widgets/summary_card.dart';
import '../widgets/task_card.dart';
import 'task_detail_screen.dart';

/// Halaman Beranda yang menampilkan ringkasan tugas dan daftar tugas kuliah.
class HomeScreen extends StatefulWidget {
  final ValueChanged<TaskModel>? onTaskTap;

  const HomeScreen({super.key, this.onTaskTap});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshTasks();
    });
  }

  Future<void> _refreshTasks() async {
    final userEmail = context.read<AuthProvider>().currentUser?.email;
    await context.read<TaskProvider>().loadTasks(userEmail: userEmail);
  }

  List<TaskModel> _getFilteredTasks(List<TaskModel> tasks) {
    if (_selectedFilter == 'Selesai') {
      return tasks.where((task) => task.isCompleted).toList();
    }
    if (_selectedFilter == 'Belum Selesai') {
      return tasks.where((task) => !task.isCompleted).toList();
    }
    return tasks;
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final taskProvider = context.watch<TaskProvider>();
    final userName = authProvider.currentUser?.name ?? 'Mahasiswa';
    final filteredTasks = _getFilteredTasks(taskProvider.allTasks);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: const Text(
          'TugasKu',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Muat ulang data',
            onPressed: taskProvider.isLoading ? null : _refreshTasks,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshTasks,
        color: const Color(0xFF1565C0),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1565C0), Color(0xFF1E88E5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 26,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.person_rounded,
                      size: 30,
                      color: Color(0xFF1565C0),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Halo, Selamat Belajar!',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                SummaryCard(
                  title: 'Semua Tugas',
                  count: taskProvider.totalTasks,
                  icon: Icons.assignment_rounded,
                  color: const Color(0xFF1565C0),
                ),
                const SizedBox(width: 8),
                SummaryCard(
                  title: 'Selesai',
                  count: taskProvider.completedTasksCount,
                  icon: Icons.check_circle_rounded,
                  color: Colors.green.shade600,
                ),
                const SizedBox(width: 8),
                SummaryCard(
                  title: 'Belum Selesai',
                  count: taskProvider.pendingTasksCount,
                  icon: Icons.pending_actions_rounded,
                  color: Colors.orange.shade700,
                ),
              ],
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['Semua', 'Belum Selesai', 'Selesai'].map((filter) {
                  final isSelected = _selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(filter),
                      selected: isSelected,
                      selectedColor: const Color(0xFF1565C0),
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : Colors.grey.shade800,
                        fontWeight: FontWeight.w600,
                      ),
                      backgroundColor: Colors.white,
                      onSelected: (_) {
                        setState(() {
                          _selectedFilter = filter;
                        });
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),
            if (taskProvider.errorMessage != null)
              Card(
                color: Colors.red.shade50,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: Colors.red.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red.shade700),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          taskProvider.errorMessage!,
                          style: TextStyle(
                            color: Colors.red.shade800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _refreshTasks,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              ),
            if (taskProvider.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(color: Color(0xFF1565C0)),
                      SizedBox(height: 12),
                      Text(
                        'Memuat daftar tugas kuliah...',
                        style: TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              )
            else if (filteredTasks.isEmpty)
              Card(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 36,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.inbox_outlined,
                        size: 54,
                        color: Colors.blue.shade200,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Belum ada tugas untuk kategori ini',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tambahkan tugas kuliah baru melalui menu Tambah Tugas di bawah.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...filteredTasks.map(
                (task) => TaskCard(
                  task: task,
                  onToggleCompleted: (_) =>
                      taskProvider.toggleTaskStatus(task),
                  onTap: () {
                    if (widget.onTaskTap != null) {
                      widget.onTaskTap!(task);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TaskDetailScreen(task: task),
                        ),
                      );
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
