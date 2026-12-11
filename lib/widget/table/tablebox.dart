import 'package:flutter/material.dart';

import '../../styles/plating_theme.dart';

class rowbox_type0 extends StatelessWidget {
  rowbox_type0({
    Key? key,
    this.Head,
  }) : super(key: key);
  String? Head;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: twounitbox(
                textin: Head ?? '',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class rowbox_type1 extends StatelessWidget {
  rowbox_type1({
    Key? key,
    this.Head,
    this.text01,
    this.text02,
  }) : super(key: key);
  String? Head;
  String? text01;
  String? text02;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: oneunitbox(
                textColor: Colors.white,
                textin: Head ?? '',
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: oneunitbox(
                textColor: Colors.white,
                textin: text01 ?? '',
              ),
            ),
            Expanded(
              flex: 2,
              child: oneunitbox(
                textColor: Colors.white,
                textin: text02 ?? '',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class rowbox_type1s extends StatelessWidget {
  rowbox_type1s({
    Key? key,
    this.Head,
    this.text01,
    this.text02,
  }) : super(key: key);
  String? Head;
  String? text01;
  String? text02;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: oneunitbox(
                textColor: Colors.white,
                textin: Head ?? '',
              ),
            ),
          ],
        ),
        Row(
          children: [
            // Expanded(
            //   flex: 2,
            //   child: oneunitbox(
            //     textin: text01 ?? '',
            //   ),
            // ),
            Expanded(
              flex: 2,
              child: oneunitbox(
                textColor: Colors.white,
                textin: text02 ?? '',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class rowbox_type2 extends StatelessWidget {
  rowbox_type2({
    Key? key,
    this.Head,
    this.text01,
    this.text02,
    this.text03,
    this.text04,
    this.text05,
  }) : super(key: key);
  String? Head;
  String? text01;
  String? text02;
  String? text03;
  String? text04;
  String? text05;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: oneunitbox(
                textColor: Colors.white,
                textin: Head ?? '',
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: oneunitbox(
                textColor: Colors.white,
                textin: text01 ?? '',
              ),
            ),
            Expanded(
              flex: 2,
              child: oneunitbox(
                textColor: Colors.white,
                textin: text02 ?? '',
              ),
            ),
            Expanded(
              flex: 2,
              child: oneunitbox(
                textColor: Colors.white,
                textin: text03 ?? '',
              ),
            ),
            Expanded(
              flex: 2,
              child: oneunitbox(
                textColor: Colors.white,
                textin: text04 ?? '',
              ),
            ),
            Expanded(
              flex: 2,
              child: oneunitbox(
                textColor: Colors.white,
                textin: text05 ?? '',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class rowbox_type0_data extends StatelessWidget {
  rowbox_type0_data({
    Key? key,
    this.Head,
  }) : super(key: key);
  String? Head;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: oneunitbox(
                textin: Head ?? '',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class rowbox_type1_datas extends StatelessWidget {
  rowbox_type1_datas({
    Key? key,
    this.Head,
    this.text01,
    this.text02,
  }) : super(key: key);
  String? Head;
  String? text01;
  String? text02;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Expanded(
        //   flex: 2,
        //   child: oneunitbox(
        //     textin: text01 ?? '',
        //   ),
        // ),
        Expanded(
          flex: 2,
          child: oneunitbox(
            textin: text02 ?? '',
          ),
        ),
      ],
    );
  }
}

class rowbox_type1_data extends StatelessWidget {
  rowbox_type1_data({
    Key? key,
    this.Head,
    this.text01,
    this.text02,
  }) : super(key: key);
  String? Head;
  String? text01;
  String? text02;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: oneunitbox(
            textin: text01 ?? '',
          ),
        ),
        Expanded(
          flex: 2,
          child: oneunitbox(
            textin: text02 ?? '',
          ),
        ),
      ],
    );
  }
}

class rowbox_type2_data extends StatelessWidget {
  rowbox_type2_data({
    Key? key,
    this.Head,
    this.text01,
    this.text02,
    this.text03,
    this.text04,
    this.text05,
    this.colorM,
  }) : super(key: key);
  String? Head;
  String? text01;
  String? text02;
  String? text03;
  String? text04;
  String? text05;
  Color? colorM;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: oneunitbox(
            textin: text01 ?? '',
          ),
        ),
        Expanded(
          flex: 2,
          child: oneunitbox(
            textin: text02 ?? '',
          ),
        ),
        Expanded(
          flex: 2,
          child: oneunitbox(
            textin: text03 ?? '',
          ),
        ),
        Expanded(
          flex: 2,
          child: oneunitbox(
            textin: text04 ?? '',
          ),
        ),
        Expanded(
          flex: 2,
          child: oneunitbox(
            textin: text05 ?? '',
          ),
        ),
      ],
    );
  }
}

class oneunitbox extends StatelessWidget {
  oneunitbox({
    Key? key,
    this.textin,
    this.textsize,
    this.textColor,
  }) : super(key: key);
  String? textin;
  double? textsize;

  /// White in the table header (dark background); default text colour in the data rows.
  Color? textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      decoration: BoxDecoration(
        border: Border.all(color: PlatingColors.line, width: 0.5),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Center(
        // one line, shrunk to fit: a wrapped date or stage name would be cut off by the row height
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            textin ?? '',
            maxLines: 1,
            style: TextStyle(
              fontSize: textsize ?? 12,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }
}

class rowboxTWOunit extends StatelessWidget {
  rowboxTWOunit({
    Key? key,
    this.text01,
    this.text02,
    this.text03,
  }) : super(key: key);
  String? text01;
  String? text02;
  String? text03;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 6,
          child: twounitbox(
            textin: text01 ?? '',
          ),
        ),
        Expanded(
          flex: 2,
          child: twounitbox(
            textin: text02 ?? '',
          ),
        ),
        Expanded(
          flex: 2,
          child: twounitbox(
            textin: text03 ?? '',
          ),
        ),
      ],
    );
  }
}

class twounitbox extends StatelessWidget {
  twounitbox({Key? key, this.textin, this.textsize}) : super(key: key);
  String? textin;
  double? textsize;
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      child: Center(
        child: Text(
          textin ?? '',
          style: TextStyle(
            fontSize: textsize ?? 12,
            color: Colors.white,
          ),
        ),
      ),
      decoration: BoxDecoration(
        border: Border.all(
          color: PlatingColors.line,
          width: 0.5,
        ),
      ),
    );
  }
}

/// A data cell the user can change: a soft yellow tint, a pencil, and a hand cursor say so.
class rowbox_type0_edit extends StatefulWidget {
  const rowbox_type0_edit({Key? key, this.Head, this.onTap, this.hint = 'Click to edit'})
      : super(key: key);
  final String? Head;
  final VoidCallback? onTap;
  final String hint;

  @override
  State<rowbox_type0_edit> createState() => _rowbox_type0_editState();
}

class _rowbox_type0_editState extends State<rowbox_type0_edit> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    // Without an action (report pages) it is an ordinary cell.
    if (widget.onTap == null) return oneunitbox(textin: widget.Head ?? '');
    final empty = (widget.Head ?? '').isEmpty || widget.Head == '-';
    return Tooltip(
      message: widget.hint,
      waitDuration: const Duration(milliseconds: 400),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            height: 30,
            decoration: BoxDecoration(
              color: _hover ? const Color(0xFFFCEBB0) : const Color(0xFFFFF8DC),
              border: Border.all(color: PlatingColors.line, width: 0.5),
            ),
            padding: const EdgeInsets.only(left: 6, right: 4),
            child: Row(
              children: [
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        empty ? 'Add' : widget.Head!,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: empty ? FontWeight.w400 : FontWeight.w600,
                          fontStyle: empty ? FontStyle.italic : FontStyle.normal,
                          color: empty ? const Color(0xFF9A8A55) : PlatingColors.ink,
                        ),
                      ),
                    ),
                  ),
                ),
                Icon(Icons.edit_rounded,
                    size: 13, color: _hover ? const Color(0xFF8A6A00) : const Color(0xFFC2A64A)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
