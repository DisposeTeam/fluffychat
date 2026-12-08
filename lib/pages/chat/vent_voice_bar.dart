import 'package:collection/collection.dart';
import 'package:fluffychat/config/vent_chat_design.dart';
import 'package:fluffychat/pages/chat/chat.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

/// [vent] The voice message playing in this chat, as a bar at the top of the
/// conversation: play / pause, the time, who sent it, and close. Tapping the
/// text scrolls to the message.
///
/// Stock FluffyChat raises a [MaterialBanner] on the app's root messenger when
/// a playing message scrolls away — embedded in Vent that banner sat over
/// every page of the host app, in stock Material styling, and its tap used
/// FluffyChat's own router. Embedded, the banner is skipped and this bar takes
/// its place, inside the chat only; leaving the chat stops the playback.
class VentVoiceBar extends StatelessWidget {
  const VentVoiceBar({super.key, required this.controller});

  final ChatController controller;

  @override
  Widget build(BuildContext context) {
    final design = VentChatDesign.of(context);
    if (design == null) return const SizedBox.shrink();
    final matrix = Matrix.of(context);
    return ValueListenableBuilder<String?>(
      valueListenable: matrix.voiceMessageEventId,
      builder: (context, eventId, _) {
        final player = matrix.audioPlayer;
        // Only a message of this chat; another chat's voice is not ours.
        final event = eventId == null
            ? null
            : controller.timeline?.events.firstWhereOrNull(
                (e) => e.eventId == eventId,
              );
        if (player == null || event == null) return const SizedBox.shrink();
        final theme = Theme.of(context);
        final ink = theme.colorScheme.onSurface;
        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
          child: Material(
            color: Color.alphaBlend(design.glassFill, design.surface),
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: design.glassBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: StreamBuilder<PlayerState>(
              stream: player.playerStateStream,
              builder: (context, _) {
                final atEnd = _atEnd(player);
                final playing = player.playing && !atEnd;
                return Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: ink,
                      ),
                      onPressed: () {
                        if (atEnd) {
                          player.seek(Duration.zero);
                          player.play();
                        } else if (player.playing) {
                          player.pause();
                        } else {
                          player.play();
                        }
                      },
                    ),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => controller.scrollToEventId(event.eventId),
                        child: StreamBuilder<Duration>(
                          stream: player.positionStream,
                          builder: (context, _) => Text(
                            '${_mmss(player.position)} / '
                            '${_mmss(player.duration ?? Duration.zero)} · '
                            '${event.senderFromMemoryOrFallback.calcDisplayname()}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: ink),
                      onPressed: () => stopVentVoice(matrix),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  static bool _atEnd(AudioPlayer player) {
    final duration = player.duration;
    return duration != null && player.position >= duration;
  }

  static String _mmss(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:'
      '${(d.inSeconds % 60).toString().padLeft(2, '0')}';
}

/// [vent] Stops whatever voice message is playing and forgets it.
void stopVentVoice(MatrixState matrix) {
  final player = matrix.audioPlayer;
  matrix.voiceMessageEventId.value = null;
  matrix.audioPlayer = null;
  player
    ?..stop()
    ..dispose();
}
