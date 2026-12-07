import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/material.dart';

typedef GeminiAnswerGenerator = Future<String> Function(String question);

class GeminiQuestionPage extends StatefulWidget {
  const GeminiQuestionPage({super.key, this.generateAnswer});

  final GeminiAnswerGenerator? generateAnswer;

  @override
  State<GeminiQuestionPage> createState() => _GeminiQuestionPageState();
}

class _GeminiQuestionPageState extends State<GeminiQuestionPage> {
  final _questionController = TextEditingController();
  String? _question;
  String? _answer;
  String? _error;
  bool _isLoading = false;

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<String> _generateAnswer(String question) async {
    final generator = widget.generateAnswer;
    if (generator != null) return generator(question);

    final model = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-4-hydrogen',
    );
    final response = await model.generateContent([Content.text(question)]);
    final answer = response.text?.trim();
    if (answer == null || answer.isEmpty) {
      throw FirebaseAIException('Gemini returned no text.');
    }
    return answer;
  }

  Future<void> _askGemini() async {
    final question = _questionController.text.trim();
    if (question.isEmpty) {
      setState(() {
        _error = 'Enter a question first.';
        _answer = null;
        _question = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _answer = null;
      _question = question;
    });

    try {
      final answer = await _generateAnswer(question);
      if (!mounted) return;
      setState(() => _answer = answer);
    } on FirebaseAIException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } on FirebaseAISdkException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gemini Hotel Assistant')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Ask Gemini a question about hotel stays.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _questionController,
            minLines: 1,
            maxLines: 4,
            textInputAction: TextInputAction.newline,
            decoration: const InputDecoration(
              labelText: 'Your question',
              hintText: 'For example: What should I pack for a hotel stay?',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _isLoading ? null : _askGemini,
            icon: _isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome),
            label: Text(_isLoading ? 'Asking Gemini...' : 'Ask Gemini'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (_question != null) ...[
            const SizedBox(height: 20),
            Card(
              child: ListTile(
                leading: const Icon(Icons.help_outline),
                title: const Text('Your question'),
                subtitle: Text(_question!),
              ),
            ),
          ],
          if (_answer != null) ...[
            Card(
              child: ListTile(
                leading: const Icon(Icons.auto_awesome),
                title: const Text('Gemini answer'),
                subtitle: Text(_answer!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
