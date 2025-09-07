import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SlideToRegisterButton extends StatefulWidget {
  final VoidCallback onRegister;
  final VoidCallback onCancel;

  const SlideToRegisterButton({super.key, required this.onRegister, required this.onCancel});

  @override
  _SlideToRegisterButtonState createState() => _SlideToRegisterButtonState();
}

class _SlideToRegisterButtonState extends State<SlideToRegisterButton> {
  double _position = 5.0; // Starting position
  bool _isRegistered = false;
  final double _circleSize = 50;
  final double _margin = 5; // Reduced gap from both sides
  double _arrowRotation = 0.0; // Rotation angle of the arrow

  @override
  void initState() {
    super.initState();
    _loadRegistrationState();
  }

  // Load the registration state from SharedPreferences
  Future<void> _loadRegistrationState() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      _isRegistered = prefs.getBool('isRegistered') ?? false; // Default to false if not set
      _position = _isRegistered ? _margin + (MediaQuery.of(context).size.width * 0.8 - _circleSize - (_margin * 2)) : _margin;
      _arrowRotation = _isRegistered ? 3.14159 : 0.0; // 180 degrees if registered
    });
  }

  // Save the registration state to SharedPreferences
  Future<void> _saveRegistrationState() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setBool('isRegistered', _isRegistered);
  }

  @override
  Widget build(BuildContext context) {
    double maxWidth = MediaQuery.of(context).size.width * 0.8 - _circleSize - (_margin * 2);

    return GestureDetector(
      onHorizontalDragUpdate: (details) {
        setState(() {
          _position += details.primaryDelta!;
          _position = _position.clamp(_margin, _margin + maxWidth); // Prevent the slider from going out of bounds
        });
      },
      onHorizontalDragEnd: (details) {
        // If user slides enough to register (80% to 100%)
        if (_position >= _margin + maxWidth * 0.85) {
          if (!_isRegistered) {
            setState(() {
              _isRegistered = true;
              _arrowRotation = 3.14159; // Rotate the arrow by 180 degrees when reaching the end
            });
            widget.onRegister(); // Trigger registration
            _saveRegistrationState(); // Save the registration state
          }
          // Animate to the end position
          _animateToPosition(_margin + maxWidth);
        } else if (_position <= _margin + maxWidth * 0.85) {
          // If user slides back enough to cancel (0% to 15%)
          if (_isRegistered) {
            setState(() {
              _isRegistered = false;
              _arrowRotation = 0.0; // Reset the arrow rotation back to original
            });
            widget.onCancel(); // Trigger cancellation
            _saveRegistrationState(); // Save the cancellation state
          }
          // Animate back to the starting position
          _animateToPosition(_margin);
        } else {
          // If the user didn't slide far enough, reset to the initial position
          _animateToPosition(_margin);
        }
      },
      child: Container(
        width: maxWidth + _circleSize + (_margin * 2),
        height: 60,
        decoration: BoxDecoration(
          color: _isRegistered ? Colors.red : Colors.green,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            Center(
              child: Text(
                _isRegistered ? "Slide Back to Cancel!" : "Slide to Register",
                style: const TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              left: _position,
              child: Container(
                width: _circleSize,
                height: _circleSize,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Transform.rotate(
                  angle: _arrowRotation, // Apply rotation to the arrow
                  child: Icon(Icons.double_arrow, color: _isRegistered ? Colors.red : Colors.green),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Method to animate the slider to a specific position
  void _animateToPosition(double targetPosition) {
    Future.delayed(const Duration(milliseconds: 50), () {
      setState(() {
        _position = targetPosition;
      });
    });
  }
}
