import 'dart:async';

import 'package:flutter/widgets.dart';

/// Typing waits briefly. The keyboard search action flushes the latest query.
class DebouncedSearchController extends TextEditingController {
  DebouncedSearchController(this._onSearch) {
    // A composition can end without changing the text or firing onChanged.
    addListener(_editingChanged);
  }

  final ValueChanged<String> _onSearch;
  Timer? _timer;
  String? _lastQuery = '';

  void _editingChanged() {
    _timer?.cancel();
    if (!value.composing.isCollapsed) return;
    final query = text.trim();
    if (query == _lastQuery) return;
    if (query.isEmpty) {
      submit(query);
    } else {
      _timer = Timer(const Duration(milliseconds: 260), () => submit(query));
    }
  }

  void submit(String value) {
    _timer?.cancel();
    final query = value.trim();
    if (query == _lastQuery) return;
    _lastQuery = query;
    _onSearch(query);
  }

  void refresh() {
    _lastQuery = null;
    submit(text);
  }

  void resetScope() {
    _lastQuery = null;
    clear();
    // clear() only notifies listeners if the editing value changed.
    submit('');
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
