import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/ai_assistant_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_theme.dart';
import '../utils/app_strings.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _Msg {
  _Msg(this.text, {required this.mine});
  final String text;
  final bool mine;
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _msgs = <_Msg>[
    _Msg(
      'Hi! I’m your SafePark AI agent. Ask me anything about car problems: it won’t '
      'start, strange noises, warning lights, tires, brakes, overheating, or how to use the app.',
      mine: false,
    ),
  ];
  bool _busy = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _busy) return;
    final ai = context.read<AiAssistantService>();
    setState(() {
      _msgs.add(_Msg(text, mine: true));
      _busy = true;
    });
    _input.clear();
    _scrollDown();
    final reply = await ai.ask(text);
    if (!mounted) return;
    setState(() {
      _msgs.add(_Msg(reply, mine: false));
      _busy = false;
    });
    _scrollDown();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: context.accentDark,
        foregroundColor: Colors.white,
        title: Text(context.tr('SafePark AI Agent'),
            style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600)),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.all(12),
              itemCount: _msgs.length + (_busy ? 1 : 0),
              itemBuilder: (_, i) {
                if (i == _msgs.length) {
                  return const _Bubble(text: 'Thinking…', mine: false, faded: true);
                }
                return _Bubble(text: _msgs[i].text, mine: _msgs[i].mine);
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              decoration: BoxDecoration(
                color: context.appCard,
                border: Border(top: BorderSide(color: context.appLine)),
              ),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: context.tr('Ask a question...'),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: context.accent),
                  onPressed: _busy ? null : _send,
                  icon: const Icon(Icons.send, size: 20),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.text, required this.mine, this.faded = false});

  final String text;
  final bool mine;
  final bool faded;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .82),
        decoration: BoxDecoration(
          color: mine ? context.accent : context.appCard,
          borderRadius: BorderRadius.circular(14),
          border: mine ? null : Border.all(color: context.appLine),
        ),
        child: Opacity(
          opacity: faded ? .6 : 1,
          child: Text(
            text,
            style: TextStyle(
              color: mine ? Colors.white : context.appInk,
              fontSize: 14,
              height: 1.4,
              fontStyle: faded ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        ),
      ),
    );
  }
}
