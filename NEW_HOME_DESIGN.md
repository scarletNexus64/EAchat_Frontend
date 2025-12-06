# Nouveau Design Home Page - Estuaire Achat

## Aperçu des changements

Le design de la page d'accueil a été complètement refactorisé pour offrir une expérience utilisateur moderne et intuitive.

## Principales modifications

### 1. Menu Latéral Collapsable
- **Emplacement** : Menu latéral gauche remplaçant le bottom navigation
- **Fonctionnalité** : Collapsable via un bouton menu dans l'en-tête
- **Contenu** :
  - Profil utilisateur avec photo
  - Navigation vers toutes les sections principales
  - Badge Premium en bas du menu
  - Version de l'application

### 2. En-tête Modernisé
- **Nouveau layout** : Bouton menu + profil utilisateur + actions
- **Position** : Fixe en haut avec ombrage subtil
- **Éléments** :
  - Bouton menu hamburger avec animation
  - Avatar utilisateur et nom
  - Boutons notifications et favoris
  - Barre de recherche avec autocomplétion

### 3. Layout Principal
- **Structure** : Layout horizontal avec menu latéral + contenu principal
- **Responsive** : Le menu se collapse automatiquement pour économiser l'espace
- **Navigation** : Plus fluide avec animations de transition

### 4. Floating Action Button
- **Position** : En bas à droite du contenu principal
- **Fonction** : Création de nouveau post
- **Design** : Maintient la couleur primaire de l'app

## Fichiers modifiés

### Nouveaux fichiers
- `lib/app/modules/index/widgets/collapsible_side_menu.dart` - Widget du menu latéral

### Fichiers modifiés
- `lib/app/modules/index/views/home_view.dart` - Refactorisation complète du layout

## Avantages du nouveau design

1. **Espace optimisé** : Plus d'espace pour le contenu principal
2. **Navigation intuitive** : Menu latéral standard des applications modernes
3. **Responsive** : S'adapte aux différentes tailles d'écran
4. **Animations fluides** : Transitions smooth pour une meilleure UX
5. **Design moderne** : Interface plus épurée et professionnelle

## Configuration technique

- Le menu utilise des animations `AnimatedContainer` pour les transitions
- Gestion de l'état avec `Obx` pour la réactivité
- Couleurs et thèmes respectent le système `AppThemeSystem`
- Compatible avec le système de localisation existant

## Usage

Le menu se toggle automatiquement via le bouton hamburger dans l'en-tête. L'état collapsed/expanded est maintenu pendant la session de l'utilisateur.