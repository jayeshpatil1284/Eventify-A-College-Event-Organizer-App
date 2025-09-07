import 'package:flutter/material.dart';
import 'package:introduction_screen/introduction_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/routes.dart';
import 'package:flutter/services.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({Key? key}) : super(key: key);

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _currentPage = 0;

  final List<Color> _backgroundColors = [
    Colors.white,
    Colors.white,
    Colors.white,
  ];

  final List<Map<String, String>> onboardingData = [
    {
      'title': 'Discover Fun and Inspiring Events',
      'body':
      'Explore a variety of campus events tailored to your passions. Get involved and create memorable experiences every day.',
      'image': 'assets/onboard/onboard1.png',
    },
    {
      'title': 'Stay Notified About Upcoming Events',
      'body':
      'Receive real-time updates and timely reminders. So you never miss any event you care about.',
      'image': 'assets/onboard/onboard2.png',
    },
    {
      'title': 'Join the Fun With Ease',
      'body':
      'Join exciting events directly from your phone with just a few taps to unlock unforgettable experiences.',
      'image': 'assets/onboard/onboard3.png',
    },
  ];

  void _onIntroEnd(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasCompletedOnboarding', true);
    Navigator.of(context).pushReplacementNamed(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    const pageDecoration = PageDecoration(
      titleTextStyle: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        color: Colors.black,
      ),
      bodyTextStyle: TextStyle(fontSize: 16),
      imagePadding: EdgeInsets.zero,
    );

    return WillPopScope(
      onWillPop: () async {
        SystemNavigator.pop(); // Exit the app
        return false;
      },
      child: Scaffold(
        extendBodyBehindAppBar: true,
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
          ),
          child: SafeArea(
            top: false,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              color: _backgroundColors[_currentPage],
              width: double.infinity,
              height: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return IntroductionScreen(
                    globalBackgroundColor: Colors.transparent,
                    pages: List.generate(onboardingData.length, (index) {
                      return PageViewModel(
                        title: onboardingData[index]['title']!,
                        bodyWidget: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 500),
                          transitionBuilder: (child, animation) {
                            final inAnimation = Tween<Offset>(
                              begin: const Offset(0, 1),
                              end: Offset.zero,
                            ).animate(animation);
                            return SlideTransition(
                              position: inAnimation,
                              child: FadeTransition(
                                  opacity: animation, child: child),
                            );
                          },
                          child: Text(
                            onboardingData[_currentPage]['body']!,
                            key: ValueKey<int>(_currentPage + 100),
                            style: pageDecoration.bodyTextStyle,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        image:
                        buildFixedSizeImage(onboardingData[index]['image']!),
                        decoration: pageDecoration,
                      );
                    }),
                    onDone: () => _onIntroEnd(context),
                    onSkip: () => _onIntroEnd(context),
                    showSkipButton: true,
                    skip: buildPillButton(
                      label: "Skip",
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      onPressed: () => _onIntroEnd(context),
                    ),
                    next: const Icon(
                      Icons.arrow_forward,
                      color: Colors.black,
                    ),
                    done: buildPillButton(
                      label: "Start",
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      onPressed: () => _onIntroEnd(context),
                    ),
                    onChange: (index) {
                      setState(() {
                        _currentPage = index;
                      });
                    },
                    dotsDecorator: const DotsDecorator(
                      size: Size(8.0, 4.0),
                      activeSize: Size(50.0, 4.0),
                      activeColor: Colors.black,
                      color: Colors.black26,
                      spacing: EdgeInsets.symmetric(horizontal: 3.0),
                      activeShape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12.0)),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12.0)),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildFixedSizeImage(String assetPath) {
    return Padding(
      padding: const EdgeInsets.only(top: 20.0),
      child: SizedBox(
        width: 300,
        height: 300,
        child: Image.asset(
          assetPath,
          fit: BoxFit.contain,
        ),
      ),
    );
  }

  Widget buildPillButton({
    required String label,
    required Color backgroundColor,
    required Color foregroundColor,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        minimumSize: const Size(140, 40),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(100),
        ),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
        elevation: 6,
      ),
      child: Text(
        label,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
