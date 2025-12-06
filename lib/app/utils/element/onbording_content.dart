import 'package:flutter/material.dart';
import 'package:eachat/app/utils/theme/app_theme_system.dart';

class OnbordingContent extends StatelessWidget {
  const OnbordingContent({
    super.key,
    this.isTextOnTop = false,
    required this.title,
    required this.description,
    required this.image,
  });

  final bool isTextOnTop;
  final String title, description, image;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Spacer(),
        if (isTextOnTop)
          OnbordTitleDescription(
            title: title,
            description: description,
          ),
        if (isTextOnTop) const Spacer(),
        Image.asset(
          color: AppThemeSystem.primaryColor,
          image,
          height: _getImageHeight(context),
        ),
        if (!isTextOnTop) const Spacer(),
        if (!isTextOnTop)
          OnbordTitleDescription(
            title: title,
            description: description,
          ),
        const Spacer(),
      ],
    );
  }

  double _getImageHeight(BuildContext context) {
    final deviceType = AppThemeSystem.getDeviceType(context);
    final screenHeight = MediaQuery.of(context).size.height;

    switch (deviceType) {
      case DeviceType.mobile:
        return screenHeight * 0.3;
      case DeviceType.tablet:
        return screenHeight * 0.32;
      case DeviceType.largeTablet:
        return screenHeight * 0.35;
      case DeviceType.iPadPro13:
        return screenHeight * 0.36;
      case DeviceType.desktop:
        return screenHeight * 0.38;
    }
  }
}

class OnbordTitleDescription extends StatelessWidget {
  const OnbordTitleDescription({
    super.key,
    required this.title,
    required this.description,
  });

  final String title, description;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: _getHorizontalPadding(context),
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: context.textStyle(
              FontSizeType.h4,
              fontWeight: FontWeight.w500,
              color: AppThemeSystem.primaryColor,
              shadows: [],
            ),
          ),
          SizedBox(height: context.elementSpacing),
          Text(
            description,
            textAlign: TextAlign.center,
            style: context.textStyle(
              FontSizeType.body1,
              color: context.secondaryTextColor,
              shadows: [],
            ),
          ),
        ],
      ),
    );
  }

  double _getHorizontalPadding(BuildContext context) {
    switch (context.deviceType) {
      case DeviceType.mobile:
        return context.horizontalPadding;
      case DeviceType.tablet:
        return context.horizontalPadding * 1.2;
      case DeviceType.largeTablet:
        return context.horizontalPadding * 1.5;
      case DeviceType.iPadPro13:
        return context.horizontalPadding * 1.8;
      case DeviceType.desktop:
        return context.horizontalPadding * 2.0;
    }
  }
}
