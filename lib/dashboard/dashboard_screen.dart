import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';
import 'task_model.dart';
import 'task_tile.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  final supabase = Supabase.instance.client;

  List<Task> tasks = [];
  final controller = TextEditingController();

  late AnimationController _fabAnimController;
  late AnimationController _listAnimController;
  late Animation<double> _fabScaleAnim;

  // Color palette
  static const Color _bg = Color(0xFF0F0F14);
  static const Color _surface = Color(0xFF1A1A24);
  static const Color _card = Color(0xFF22222E);
  static const Color _accent = Color(0xFF6C63FF);
  static const Color _accentAlt = Color(0xFFFF6584);
  static const Color _accentGold = Color(0xFFFFD166);
  static const Color _textPrimary = Color(0xFFF0F0F8);
  static const Color _textSecondary = Color(0xFF8888AA);
  static const Color _border = Color(0xFF2E2E3E);

  @override
  void initState() {
    super.initState();
    _fabAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _listAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fabScaleAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fabAnimController, curve: Curves.elasticOut),
    );
    loadTasks();
    realtime();
    _fabAnimController.forward();
  }

  @override
  void dispose() {
    _fabAnimController.dispose();
    _listAnimController.dispose();
    controller.dispose();
    super.dispose();
  }

  /// LOAD TASKS
  loadTasks() async {
    final data =
    await supabase.from('tasks').select().order('created_at');
    tasks = data.map((e) => Task.fromJson(e)).toList();
    setState(() {});
    _listAnimController
      ..reset()
      ..forward();
  }

  /// REALTIME LISTENER
  realtime() {
    supabase
        .channel('tasks')
        .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'tasks',
        callback: (payload) => loadTasks())
        .subscribe();
  }

  /// ADD TASK
  addTask() async {
    if (controller.text.isEmpty) return;
    final user = supabase.auth.currentUser;
    await supabase.from("tasks").insert({
      "title": controller.text,
      "user_id": user!.id,
      "is_completed": false
    });
    controller.clear();
    loadTasks();
  }

  int get completedCount => tasks.where((t) => t.completed).length;
  double get progress =>
      tasks.isEmpty ? 0 : completedCount / tasks.length;

  /// CONFIRM DELETE
  confirmDelete(String id) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.7),
      builder: (_) => Dialog(
        backgroundColor: _card,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: _accentAlt.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.delete_outline_rounded,
                    color: _accentAlt, size: 28),
              ),
              const SizedBox(height: 20),
              const Text(
                "Delete Task",
                style: TextStyle(
                  color: _textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "This action cannot be undone.\nAre you sure?",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _textSecondary,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: _OutlineBtn(
                      label: "Cancel",
                      onTap: () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _FilledBtn(
                      label: "Delete",
                      color: _accentAlt,
                      onTap: () async {
                        await supabase
                            .from("tasks")
                            .delete()
                            .eq("id", id);
                        Navigator.pop(context);
                        loadTasks();
                      },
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

  /// EDIT TASK
  editTask(String id, String title) {
    controller.text = title;
    _showTaskSheet(
      title: "Edit Task",
      hint: "Task name",
      actionLabel: "Update",
      onAction: () async {
        await supabase
            .from("tasks")
            .update({"title": controller.text}).eq("id", id);
        Navigator.pop(context);
        loadTasks();
      },
    );
  }

  /// OPEN ADD DIALOG
  openAddDialog() {
    controller.clear();
    _showTaskSheet(
      title: "New Task",
      hint: "What needs to be done?",
      actionLabel: "Add Task",
      onAction: () {
        addTask();
        Navigator.pop(context);
      },
    );
  }

  /// SHARED BOTTOM SHEET
  _showTaskSheet({
    required String title,
    required String hint,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 32,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: const TextStyle(
                color: _textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _border, width: 1.5),
              ),
              child: TextField(
                controller: controller,
                autofocus: true,
                style: const TextStyle(color: _textPrimary, fontSize: 15),
                cursorColor: _accent,
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle:
                  const TextStyle(color: _textSecondary, fontSize: 15),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 16),
                  prefixIcon: const Icon(Icons.edit_note_rounded,
                      color: _textSecondary),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_accent, Color(0xFF9B93FF)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: _accent.withOpacity(0.35),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: onAction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(
                    actionLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// LOGOUT CONFIRMATION
  _confirmLogout() {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.7),
      builder: (_) => Dialog(
        backgroundColor: _card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: _accentAlt.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.logout_rounded,
                    color: _accentAlt, size: 26),
              ),
              const SizedBox(height: 20),
              const Text(
                "Sign Out",
                style: TextStyle(
                  color: _textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "You'll be returned to the\nlogin screen.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _textSecondary,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: _OutlineBtn(
                      label: "Cancel",
                      onTap: () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _FilledBtn(
                      label: "Sign Out",
                      color: _accentAlt,
                      onTap: () async {
                        Navigator.pop(context);
                        await supabase.auth.signOut();
                      },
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

  /// THEME TOGGLE
  toggleTheme() {
    themeNotifier.value =
    themeNotifier.value == ThemeMode.dark
        ? ThemeMode.light
        : ThemeMode.dark;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: themeNotifier,
      builder: (context, mode, _) {
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,

          body: CustomScrollView(
            slivers: [

              /// ── HEADER ──────────────────────────────────────────
              SliverToBoxAdapter(
                child: _buildHeader(),
              ),

              /// ── PROGRESS CARD ───────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _buildProgressCard(),
                ),
              ),

              /// ── SECTION TITLE ───────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "My Tasks",
                        style: TextStyle(
                          color: _textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: _accent.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          "${tasks.length} total",
                          style: const TextStyle(
                            color: _accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              /// ── TASK LIST / EMPTY STATE ──────────────────────────
              tasks.isEmpty
                  ? SliverFillRemaining(
                child: _buildEmptyState(),
              )
                  : SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                        (context, index) {
                      final task = tasks[index];

                      return AnimatedBuilder(
                        animation: _listAnimController,
                        builder: (_, child) {
                          final delay = index * 0.08;

                          final anim = CurvedAnimation(
                            parent: _listAnimController,
                            curve: Interval(
                              delay.clamp(0.0, 1.0),
                              (delay + 0.4).clamp(0.0, 1.0),
                              curve: Curves.easeOutCubic,
                            ),
                          );

                          return FadeTransition(
                            opacity: anim,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.3),
                                end: Offset.zero,
                              ).animate(anim),
                              child: child,
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _ModernTaskCard(
                            task: task,
                            onToggle: (val) async {
                              await supabase
                                  .from("tasks")
                                  .update({"is_completed": val})
                                  .eq("id", task.id);

                              loadTasks();
                            },
                            onDelete: () => confirmDelete(task.id),
                            onEdit: () => editTask(task.id, task.title),
                          ),
                        ),
                      );
                    },
                    childCount: tasks.length,
                  ),
                ),
              ),
            ],
          ),

          /// ── FAB ─────────────────────────────────────────────
          floatingActionButton: ScaleTransition(
            scale: _fabScaleAnim,
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_accent, Color(0xFF9B93FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: _accent.withOpacity(0.45),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: openAddDialog,
                  child: const Padding(
                    padding:
                    EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded,
                            color: Colors.white, size: 22),
                        SizedBox(width: 8),
                        Text(
                          "Add Task",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// ── HEADER ────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, MediaQuery.of(context).padding.top + 20, 20, 28),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF14141F), Color(0xFF1A1A28)],
        ),
      ),
      child: Row(
        children: [
          /// Logo
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_accent, Color(0xFF9B93FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: _accent.withOpacity(0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(Icons.task_alt_rounded,
                color: Colors.white, size: 24),
          ),

          const SizedBox(width: 14),

          /// Title
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "TaskHub",
                  style: TextStyle(
                    color: _textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
                Text(
                  tasks.isEmpty
                      ? "No tasks yet"
                      : "$completedCount of ${tasks.length} completed",
                  style: const TextStyle(
                    color: _textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          /// Theme toggle
          _IconBtn(
            icon: themeNotifier.value == ThemeMode.dark
                ? Icons.wb_sunny_rounded
                : Icons.nights_stay_rounded,
            onTap: toggleTheme,
          ),

          const SizedBox(width: 10),

          /// Avatar with popup menu
          _AvatarMenu(
            email: supabase.auth.currentUser?.email ?? '',
            onLogout: _confirmLogout,
          ),
        ],
      ),
    );
  }

  /// ── PROGRESS CARD ─────────────────────────────────────────────
  Widget _buildProgressCard() {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _accent.withOpacity(0.2),
            const Color(0xFF9B93FF).withOpacity(0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _accent.withOpacity(0.2), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Today's Progress",
                style: TextStyle(
                  color: _textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                "${(progress * 100).toInt()}%",
                style: const TextStyle(
                  color: _accent,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: _surface,
              valueColor:
              const AlwaysStoppedAnimation<Color>(_accent),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _StatChip(
                icon: Icons.check_circle_rounded,
                label: "$completedCount Done",
                color: const Color(0xFF4CC9A4),
              ),
              const SizedBox(width: 10),
              _StatChip(
                icon: Icons.radio_button_unchecked_rounded,
                label: "${tasks.length - completedCount} Left",
                color: _accentGold,
              ),
              const SizedBox(width: 10),
              _StatChip(
                icon: Icons.list_alt_rounded,
                label: "${tasks.length} Total",
                color: _accentAlt,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// ── EMPTY STATE ───────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: _accent.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.task_alt_rounded,
              size: 48,
              color: _accent,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            "All clear!",
            style: TextStyle(
              color: _textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "No tasks here. Add one to get started.",
            style: TextStyle(color: _textSecondary, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  MODERN TASK CARD
// ═══════════════════════════════════════════════════════════

class _ModernTaskCard extends StatefulWidget {
  final Task task;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const _ModernTaskCard({
    required this.task,
    required this.onToggle,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  State<_ModernTaskCard> createState() => _ModernTaskCardState();
}

class _ModernTaskCardState extends State<_ModernTaskCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _checkAnim;

  static const Color _card = Color(0xFF22222E);
  static const Color _border = Color(0xFF2E2E3E);
  static const Color _accent = Color(0xFF6C63FF);
  static const Color _accentAlt = Color(0xFFFF6584);
  static const Color _textPrimary = Color(0xFFF0F0F8);
  static const Color _textSecondary = Color(0xFF8888AA);
  static const Color _done = Color(0xFF4CC9A4);

  @override
  void initState() {
    super.initState();
    _checkAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      value: widget.task.completed ? 1.0 : 0.0,
    );
  }

  @override
  void dispose() {
    _checkAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCompleted = widget.task.completed;

    return GestureDetector(
      onTap: () {
        widget.onToggle(!isCompleted);
        if (!isCompleted) {
          _checkAnim.forward();
        } else {
          _checkAnim.reverse();
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: isCompleted
              ? _done.withOpacity(0.06)
              : _card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isCompleted
                ? _done.withOpacity(0.25)
                : _border,
            width: 1.5,
          ),
          boxShadow: isCompleted
              ? []
              : [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            /// Checkbox
            GestureDetector(
              onTap: () {
                widget.onToggle(!isCompleted);
                if (!isCompleted) {
                  _checkAnim.forward();
                } else {
                  _checkAnim.reverse();
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: isCompleted ? _done : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isCompleted ? _done : _border,
                    width: 2,
                  ),
                ),
                child: isCompleted
                    ? const Icon(Icons.check_rounded,
                    color: Colors.white, size: 16)
                    : null,
              ),
            ),

            const SizedBox(width: 14),

            /// Title
            Expanded(
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 250),
                style: TextStyle(
                  color: isCompleted ? _textSecondary : _textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  decoration: isCompleted
                      ? TextDecoration.lineThrough
                      : TextDecoration.none,
                  decorationColor: _textSecondary,
                  letterSpacing: -0.1,
                ),
                child: Text(widget.task.title),
              ),
            ),

            const SizedBox(width: 8),

            /// Edit btn
            _CardAction(
              icon: Icons.edit_outlined,
              color: _accent,
              onTap: widget.onEdit,
            ),

            const SizedBox(width: 8),

            /// Delete btn
            _CardAction(
              icon: Icons.delete_outline_rounded,
              color: _accentAlt,
              onTap: widget.onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  SMALL HELPERS
// ═══════════════════════════════════════════════════════════

class _CardAction extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _CardAction(
      {required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatChip(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _IconBtn({required this.icon, required this.onTap});

  static const Color _surface = Color(0xFF1A1A24);
  static const Color _border = Color(0xFF2E2E3E);
  static const Color _textSecondary = Color(0xFF8888AA);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _border, width: 1.5),
        ),
        child: Icon(icon, color: _textSecondary, size: 20),
      ),
    );
  }
}

class _OutlineBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _OutlineBtn({required this.label, required this.onTap});

  static const Color _border = Color(0xFF2E2E3E);
  static const Color _textSecondary = Color(0xFF8888AA);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border, width: 1.5),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: _textSecondary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _FilledBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _FilledBtn(
      {required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  AVATAR MENU  (profile + logout popup)
// ═══════════════════════════════════════════════════════════

class _AvatarMenu extends StatelessWidget {
  final String email;
  final VoidCallback onLogout;

  const _AvatarMenu({required this.email, required this.onLogout});

  static const Color _card         = Color(0xFF22222E);
  static const Color _surface      = Color(0xFF1A1A24);
  static const Color _accent       = Color(0xFF6C63FF);
  static const Color _accentAlt    = Color(0xFFFF6584);
  static const Color _textPrimary  = Color(0xFFF0F0F8);
  static const Color _textSecondary= Color(0xFF8888AA);
  static const Color _border       = Color(0xFF2E2E3E);

  String get _initials {
    if (email.isEmpty) return '?';
    final parts = email.split('@').first.split('.');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return email[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      offset: const Offset(0, 52),
      color: _card,
      shadowColor: Colors.black54,
      elevation: 12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: _border, width: 1.5),
      ),
      onSelected: (value) {
        if (value == 'logout') onLogout();
      },
      itemBuilder: (_) => [
        /// ── Profile header (non-selectable) ──────────────────
        PopupMenuItem<String>(
          enabled: false,
          padding: EdgeInsets.zero,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                /// Avatar circle with initials
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_accent, Color(0xFF9B93FF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _accent.withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      _initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "My Account",
                        style: TextStyle(
                          color: _textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email.isEmpty ? 'No email' : email,
                        style: const TextStyle(
                          color: _textSecondary,
                          fontSize: 11,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        /// ── Divider ──────────────────────────────────────────
        PopupMenuItem<String>(
          enabled: false,
          padding: EdgeInsets.zero,
          height: 1,
          child: Container(height: 1, color: _border),
        ),

        /// ── Logout ───────────────────────────────────────────
        PopupMenuItem<String>(
          value: 'logout',
          padding: EdgeInsets.zero,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _accentAlt.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.logout_rounded,
                      color: _accentAlt, size: 18),
                ),
                const SizedBox(width: 12),
                const Text(
                  "Log Out",
                  style: TextStyle(
                    color: _accentAlt,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],

      /// ── Avatar trigger button ─────────────────────────────
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_accent, Color(0xFF9B93FF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          shape: BoxShape.circle,
          border: Border.all(color: _border, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: _accent.withOpacity(0.25),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Center(
          child: Text(
            _initials,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}