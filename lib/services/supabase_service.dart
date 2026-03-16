import 'package:supabase_flutter/supabase_flutter.dart';
import '../dashboard/task_model.dart';

class SupabaseService {

  final supabase = Supabase.instance.client;

  Future<List<Task>> getTasks() async {

    final data = await supabase
        .from('tasks')
        .select()
        .order('created_at');

    return data.map((e) => Task.fromJson(e)).toList();
  }

  Future addTask(String title) async {

    final user = supabase.auth.currentUser;

    await supabase.from('tasks').insert({
      'title': title,
      'user_id': user!.id,
      'is_completed': false
    });
  }

  Future deleteTask(String id) async {

    await supabase
        .from('tasks')
        .delete()
        .eq('id', id);
  }

  Future updateTask(String id, bool status) async {

    await supabase
        .from("tasks")
        .update({"is_completed": status})
        .eq("id", id);
  }

  Future editTask(String id, String title) async {

    await supabase
        .from("tasks")
        .update({"title": title})
        .eq("id", id);
  }
}