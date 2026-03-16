import 'package:flutter/material.dart';
import 'task_model.dart';

class TaskTile extends StatelessWidget {

  final Task task;
  final Function(bool?) onToggle;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {

    return Card(

      elevation: 2,

      margin: const EdgeInsets.only(bottom:12),

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),

      child: ListTile(

        leading: Checkbox(
          value: task.completed,
          onChanged: onToggle,
        ),

        title: Text(
          task.title,
          style: TextStyle(
            fontSize:16,
            decoration: task.completed
                ? TextDecoration.lineThrough
                : null,
          ),
        ),

        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [

            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: onEdit,
            ),

            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: onDelete,
            ),

          ],
        ),
      ),
    );
  }
}