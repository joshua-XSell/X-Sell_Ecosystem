import 'package:flutter/material.dart';

class AppTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool requiredMark;
  final TextInputType? keyboard;
  final int maxLines;

  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.requiredMark = false,
    this.keyboard,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: requiredMark ? '$label*' : label),
      validator: (v) {
        if (requiredMark && (v == null || v.isEmpty)) return 'Required';
        return null;
      },
    );
  }
}

class SelectField extends StatelessWidget {
  final String label;
  final String? value;
  final bool requiredMark;
  final List<String> options;
  final void Function(String value) onChanged;

  const SelectField({
    super.key,
    required this.label,
    this.value,
    this.requiredMark = false,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return _SelectFieldCore(
      label: label,
      value: value,
      requiredMark: requiredMark,
      options: options,
      onChanged: onChanged,
    );
  }
}

class _SelectFieldCore extends StatefulWidget {
  final String label;
  final String? value;
  final bool requiredMark;
  final List<String> options;
  final void Function(String value) onChanged;

  const _SelectFieldCore({
    required this.label,
    this.value,
    required this.requiredMark,
    required this.options,
    required this.onChanged,
  });

  @override
  State<_SelectFieldCore> createState() => _SelectFieldCoreState();
}

class _SelectFieldCoreState extends State<_SelectFieldCore> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value ?? '');
  }

  @override
  void didUpdateWidget(covariant _SelectFieldCore oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _controller.text = widget.value ?? '';
    }
  }

  void _openSheet() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 4,
                  width: 40,
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Text(
                  widget.label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: widget.options.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final opt = widget.options[index];
                      return ListTile(
                        title: Text(opt),
                        onTap: () => Navigator.pop(context, opt),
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
    if (result != null) {
      widget.onChanged(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: _controller,
      readOnly: true,
      onTap: _openSheet,
      decoration: InputDecoration(
        labelText: widget.requiredMark ? '${widget.label}*' : widget.label,
        suffixIcon: const Icon(Icons.arrow_drop_down),
      ),
      validator: (v) {
        if (widget.requiredMark && (v == null || v.isEmpty)) return 'Required';
        return null;
      },
    );
  }
}

class SearchSelectField extends StatefulWidget {
  final String label;
  final String? valueLabel;
  final bool requiredMark;
  final Future<List<String>> Function(String query) loader;
  final void Function(String value) onChanged;

  const SearchSelectField({
    super.key,
    required this.label,
    this.valueLabel,
    this.requiredMark = false,
    required this.loader,
    required this.onChanged,
  });

  @override
  State<SearchSelectField> createState() => _SearchSelectFieldState();
}

class _SearchSelectFieldState extends State<SearchSelectField> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.text = widget.valueLabel ?? '';
  }

  @override
  void didUpdateWidget(covariant SearchSelectField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.valueLabel != oldWidget.valueLabel) {
      _controller.text = widget.valueLabel ?? '';
    }
  }

  void _openSheet() async {
    final result = await showModalBottomSheet<String>(
      isScrollControlled: true,
      context: context,
      builder: (context) {
        final searchCtl = TextEditingController();
        final list = ValueNotifier<List<String>>([]);
        Future<void> fetch() async {
          list.value = await widget.loader(searchCtl.text.trim());
        }

        searchCtl.addListener(fetch);
        fetch();
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: searchCtl,
                  decoration: const InputDecoration(
                    hintText: 'Search...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ValueListenableBuilder<List<String>>(
                    valueListenable: list,
                    builder: (context, items, _) {
                      return ListView.separated(
                        shrinkWrap: true,
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) => ListTile(
                          title: Text(items[index]),
                          onTap: () => Navigator.pop(context, items[index]),
                        ),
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
    if (result != null) widget.onChanged(result);
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: _controller,
      readOnly: true,
      onTap: _openSheet,
      decoration: InputDecoration(
        labelText: widget.requiredMark ? '${widget.label}*' : widget.label,
        suffixIcon: const Icon(Icons.arrow_drop_down),
      ),
      validator: (v) {
        if (widget.requiredMark && (v == null || v.isEmpty)) return 'Required';
        return null;
      },
    );
  }
}
