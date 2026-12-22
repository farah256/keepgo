import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:keepgo/utils/app_theme.dart';

const List<String> motivations = [
  'One thing at a time.',
  'Small steps, big joy.',
  'You have got this.',
  'Make today count.',
  'Progress, not perfection.',
  'Start small. Start now.',
  'Clear mind, light desk.',
  'Finish one, smile once.',
  'Done is delightful.',
  'Breathe, pick one, begin.',
  'Today is a fresh page.',
  'Tiny wins add up.',
  'Be proud of every step.',
  'Your future self says thanks.',
  'Keep going, you are glowing.',
  'Little by little, you bloom.',
  'Today, choose joy and one task.',
  'Your pace is perfect.',
  'Begin where you are.',
  'One brave step is enough.',
  'Make it small, make it done.',
  'Good things take a little time.',
  'You are doing better than you think.',
  'Light heart, clear desk.',
  'Shine a little today.',
  'Focus is a gift to yourself.',
  'Every check is a tiny celebration.',
  'Slow and steady still arrives.',
  'Plant one seed today.',
  'Your effort counts, always.',
  'Brighter days start with one step.',
  'Trust the process, enjoy the path.',
  'Be kind to yourself, then begin.',
  'A calm mind finishes more.',
  'Do it with a smile.',
  'You are building something lovely.',
  'Today is yours to shape.',
  'Tidy mind, happy day.',
  'Courage looks like starting.',
  'One page at a time.',
  'Gentle progress is still progress.',
  'Let today be a good one.',
  'Make room for what matters.',
  'Choose three, finish with joy.',
  'Your habits are your garden.',
  'Showing up is the magic.',
  'Today deserves your best smile.',
  'Done beats perfect.',
  'Keep it simple, keep it sunny.',
  'Small wins, big sparkle.',
  'Rest, then rise and begin.',
  'You are closer than yesterday.',
  'Fresh start, bright heart.',
  'Your future is built today.',
  'Take a breath, then take a step.',
  'Joy lives in the little things.',
  'Believe in your next step.',
  'Be the sunshine on your own list.',
  'Finish it, feel the glow.',
  'Steady steps make big journeys.',
];

// The current phrase, shared by every screen: a different one each day.
// Tap the banner anywhere and it changes everywhere.
final ValueNotifier<int> motivationIndex = ValueNotifier<int>(
  (DateTime.now().millisecondsSinceEpoch ~/ 86400000) % motivations.length,
);

class MotivationBanner extends StatelessWidget {
  const MotivationBanner({super.key});

  // Always room for TWO lines: 2 lines x font size 28 x line height 1.2 = 67,
  // plus a little extra. If you change the font size, change this too:
  // fontSize * 1.2 * 2 + 5
  static const double bannerHeight = 72;

  @override
  Widget build(BuildContext context) {
    return Container(
      // the space around the banner. Change these four numbers as you like.
      margin: const EdgeInsets.fromLTRB(4, 20, 4, 20),
      height: bannerHeight, // the banner never grows or shrinks
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          motivationIndex.value =
              (motivationIndex.value + 1) % motivations.length;
        },
        child: Row(
          children: [
            const SizedBox(width: 12),
            Expanded(
              // the clip keeps the sliding text inside the banner's own box
              child: ClipRect(
                child: ValueListenableBuilder<int>(
                  valueListenable: motivationIndex,
                  builder: (context, index, _) {
                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      transitionBuilder: (child, animation) {
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.4),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        );
                      },
                      child: Align(
                        key: ValueKey(index), // a new key = play the animation
                        alignment: Alignment.centerLeft,
                        child: Text(
                          motivations[index],
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.fredoka(
                            fontSize: 28,
                            height: 1.2,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
