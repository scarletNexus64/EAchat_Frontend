import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // 🆕 AJOUTÉ pour SystemNavigator.pop()
import 'package:get/get.dart' hide Trans;
import 'package:easy_localization/easy_localization.dart';
import 'package:eachat/app/data/models/maintenance_status.dart';
import 'package:eachat/app/data/services/maintenance_service.dart';
import 'package:eachat/app/utils/theme/ngoma_theme.dart';
import 'package:eachat/app/routes/app_pages.dart';

class MaintenanceView extends StatefulWidget {
  final MaintenanceStatus? maintenanceInfo;

  const MaintenanceView({super.key, this.maintenanceInfo});

  @override
  State<MaintenanceView> createState() => _MaintenanceViewState();
}

class _MaintenanceViewState extends State<MaintenanceView>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  final MaintenanceService _maintenanceService = Get.find<MaintenanceService>();

  bool _isChecking = false;
  String _statusMessage = '';

  @override
  void initState() {
    super.initState();
    _initAnimations();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _setupInitialMessage();
  }

  void _initAnimations() {
    // Animation de pulsation pour l'icône seulement
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));
  }

  void _setupInitialMessage() {
    if (widget.maintenanceInfo != null) {
      _statusMessage = widget.maintenanceInfo!.formattedMessage;
    } else {
      _statusMessage = context.tr('maintenance_message_default');
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  // 🆕 NOUVELLE MÉTHODE: Gérer le retour en arrière (fermer l'app)
  Future<bool> _onWillPop() async {
    // Afficher dialogue de confirmation pour fermer l'app
    final shouldExit = await Get.dialog<bool>(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(16),
            border:
                Border.all(color: ngoma.primaryColor.withValues(alpha: 0.3)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.exit_to_app,
                color: ngoma.primaryColor,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(
                context.tr('maintenance_close_app_title'),
                style: TextStyle(
                  color: ngoma.tertiaryColor,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                context.tr('maintenance_close_app_message'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: ngoma.tertiaryColor.withValues(alpha: 0.7),
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Get.back(result: false),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text(
                        context.tr('maintenance_stay'),
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Get.back(result: true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ngoma.primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text(
                        context.tr('maintenance_exit'),
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );

    if (shouldExit == true) {
      // Fermer complètement l'application
      SystemNavigator.pop();
      return true;
    }

    return false; // Ne pas fermer, rester sur la page maintenance
  }

  Future<void> _checkAndRetry() async {
    final checkingStatus = context.tr('maintenance_checking_status');
    final completedMsg = context.tr('maintenance_completed');
    final stillActiveMsg = context.tr('maintenance_still_active');
    final checkFailedMsg = context.tr('maintenance_check_failed');
    final connectionErrorMsg = context.tr('maintenance_connection_error');

    setState(() {
      _isChecking = true;
      _statusMessage = checkingStatus;
    });

    try {
      final status =
          await _maintenanceService.checkMaintenanceStatus(forceRefresh: true);

      if (!status.maintenanceMode) {
        // Maintenance désactivée, on peut revenir à l'app
        _showTemporaryMessage(completedMsg, isError: false);
        await Future.delayed(const Duration(milliseconds: 1000));

        // 🆕 NAVIGATION SÉCURISÉE: Remplacer complètement la pile de navigation
        Get.offAllNamed(Routes.MAIN);
      } else {
        // Toujours en maintenance
        setState(() {
          _statusMessage = status.formattedMessage;
        });

        // Feedback visuel
        _showTemporaryMessage(stillActiveMsg, isError: true);
      }
    } catch (e) {
      setState(() {
        _statusMessage = checkFailedMsg;
      });

      _showTemporaryMessage(connectionErrorMsg, isError: true);
    } finally {
      setState(() {
        _isChecking = false;
      });
    }
  }

  void _showTemporaryMessage(String message, {bool isError = false}) {
    Get.showSnackbar(GetSnackBar(
      message: message,
      backgroundColor: isError
          ? Colors.red.withValues(alpha: 0.9)
          : Colors.green.withValues(alpha: 0.9),
      duration: const Duration(seconds: 3),
      borderRadius: 12,
      margin: const EdgeInsets.all(16),
      animationDuration: const Duration(milliseconds: 300),
      icon: Icon(
        isError ? Icons.error : Icons.check_circle,
        color: Colors.white,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isTablet = screenSize.width > 600;

    // 🆕 WRAP AVEC PopScope POUR BLOQUER LE RETOUR
    return PopScope(
      canPop: false, // Empêcher le retour automatique
      onPopInvoked: (didPop) async {
        if (!didPop) {
          // L'utilisateur a essayé de revenir en arrière
          await _onWillPop();
        }
      },
      child: Scaffold(
        backgroundColor: ngoma.darkColor,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                ngoma.darkColor,
                ngoma.darkColor.withValues(alpha: 0.8),
                Colors.black.withValues(alpha: 0.9),
              ],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isTablet ? 60 : 24,
                vertical: 40,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Icône animée
                  _buildAnimatedIcon(isTablet),

                  SizedBox(height: isTablet ? 40 : 32),

                  // Titre principal
                  _buildMainTitle(isTablet),

                  SizedBox(height: isTablet ? 24 : 20),

                  // Message de maintenance
                  _buildMaintenanceMessage(isTablet),

                  SizedBox(height: isTablet ? 40 : 32),

                  // Informations supplémentaires
                  _buildAdditionalInfo(isTablet),

                  SizedBox(height: isTablet ? 48 : 40),

                  // Bouton de réessai
                  _buildRetryButton(isTablet),

                  SizedBox(height: isTablet ? 32 : 24),

                  // Footer avec informations de contact
                  _buildFooter(isTablet),

                  SizedBox(height: isTablet ? 24 : 16),

                  // 🆕 NOUVEAU: Bouton pour fermer l'app
                  _buildExitButton(isTablet),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedIcon(bool isTablet) {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _pulseAnimation.value,
          child: Container(
            width: isTablet ? 120 : 100,
            height: isTablet ? 120 : 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  ngoma.primaryColor.withValues(alpha: 0.8),
                  ngoma.primaryColor.withValues(alpha: 0.4),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: ngoma.primaryColor.withValues(alpha: 0.3),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Icon(
              Icons.build_circle_outlined,
              size: isTablet ? 60 : 50,
              color: Colors.white,
            ),
          ),
        );
      },
    );
  }

  Widget _buildMainTitle(bool isTablet) {
    return Text(
      context.tr('maintenance_title'),
      style: TextStyle(
        fontSize: isTablet ? 32 : 28,
        fontWeight: FontWeight.bold,
        color: ngoma.tertiaryColor,
        letterSpacing: -0.5,
      ),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildMaintenanceMessage(bool isTablet) {
    return Container(
      padding: EdgeInsets.all(isTablet ? 24 : 20),
      decoration: BoxDecoration(
        color: Colors.grey[850]?.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: ngoma.primaryColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Text(
        _statusMessage,
        style: TextStyle(
          fontSize: isTablet ? 18 : 16,
          color: ngoma.tertiaryColor.withValues(alpha: 0.9),
          height: 1.5,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildAdditionalInfo(bool isTablet) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.access_time,
              color: ngoma.primaryColor,
              size: isTablet ? 24 : 20,
            ),
            SizedBox(width: 8),
            Text(
              context.tr('maintenance_estimated_duration').replaceAll(
                  '{duration}',
                  widget.maintenanceInfo?.estimatedDuration ??
                      context.tr('maintenance_few_minutes')),
              style: TextStyle(
                fontSize: isTablet ? 16 : 14,
                color: ngoma.tertiaryColor.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
        SizedBox(height: isTablet ? 16 : 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.update,
              color: ngoma.primaryColor,
              size: isTablet ? 24 : 20,
            ),
            SizedBox(width: 8),
            Text(
              context.tr('maintenance_updating_services'),
              style: TextStyle(
                fontSize: isTablet ? 16 : 14,
                color: ngoma.tertiaryColor.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRetryButton(bool isTablet) {
    return SizedBox(
      width: isTablet ? 300 : double.infinity,
      height: isTablet ? 56 : 52,
      child: ElevatedButton.icon(
        onPressed: _isChecking ? null : _checkAndRetry,
        style: ElevatedButton.styleFrom(
          backgroundColor: ngoma.primaryColor,
          foregroundColor: Colors.white,
          elevation: 8,
          shadowColor: ngoma.primaryColor.withValues(alpha: 0.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        icon: _isChecking
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Icon(Icons.refresh, size: isTablet ? 24 : 22),
        label: Text(
          _isChecking
              ? context.tr('maintenance_checking')
              : context.tr('retry'),
          style: TextStyle(
            fontSize: isTablet ? 18 : 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(bool isTablet) {
    return Column(
      children: [
        Text(
          context.tr('maintenance_thank_you'),
          style: TextStyle(
            fontSize: isTablet ? 16 : 14,
            color: ngoma.tertiaryColor.withValues(alpha: 0.6),
            fontStyle: FontStyle.italic,
          ),
        ),
        SizedBox(height: 8),
        Text(
          context.tr('maintenance_support_contact'),
          style: TextStyle(
            fontSize: isTablet ? 14 : 12,
            color: ngoma.tertiaryColor.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }

  // 🆕 NOUVEAU: Bouton pour fermer l'application
  Widget _buildExitButton(bool isTablet) {
    return TextButton.icon(
      onPressed: () async {
        final shouldExit = await _onWillPop();
        // La méthode _onWillPop gère déjà la fermeture
      },
      style: TextButton.styleFrom(
        padding: EdgeInsets.symmetric(
          horizontal: isTablet ? 24 : 16,
          vertical: isTablet ? 12 : 8,
        ),
      ),
      icon: Icon(
        Icons.exit_to_app,
        color: Colors.grey,
        size: isTablet ? 20 : 18,
      ),
      label: Text(
        context.tr('maintenance_close_app_button'),
        style: TextStyle(
          color: Colors.grey,
          fontSize: isTablet ? 16 : 14,
        ),
      ),
    );
  }
}
