/// Whether a line's data can be trusted right now, as one of three different faults.
enum LineLink {
  /// Not read yet since the app opened.
  checking,

  /// MES answered and it is talking to the PLC.
  online,

  /// MES answered but has lost the PLC: a PLC or PLC-network problem.
  plcOffline,

  /// The MES of the PC that records the line did not answer: that PC or the network to it.
  mesUnreachable,
}
