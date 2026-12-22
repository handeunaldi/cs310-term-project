# Places To Go

A Flutter mobile application that helps people choose restaurants and cafés through search and successive rounds of elimination.

## Group Information

**CS310 Mobile Application Development · Group 6**

| Group Member | Student ID |
| --- | --- |
| Yusuf Ali Matyar | 34128 |
| Hande Ünaldı | 35617 |
| Tuna Genç | 34506 |

## App Overview

Places To Go addresses the difficulty of narrowing down many venue options when planning an outing. Its intended users are students, young adults and anyone choosing somewhere to eat or meet friends. Our testing focuses on restaurants and cafés across Istanbul.

Users search for a kind of place, swipe through the matching venues and narrow their shortlist in rounds until one place is left. Saved places appear on the user's profile. Users can plan with friends in crews, vote on the places shared with a crew, find other people in Explore and add them as friends.

## Features

| Feature | Current implementation |
| --- | --- |
| Accounts | Sign up, log in and log out with Firebase Email/Password Authentication. The session is kept after the app is reopened. |
| Place search | Home sends the query or a suggestion chip to the search service, which returns matching demo venues from `assets/data/places.json`. |
| Swipe selection | Pick Your Spots shows one venue per card. Swiping right or the heart button likes it, swiping left or the cross button skips it. |
| Elimination rounds | Liked places go on to the next round until one place is left. **Done** keeps the current places at any time. |
| Saved places | Your Picks saves the chosen places to the user's profile. A saved place can be opened, removed or shared with a crew. |
| Crews | Create, join with a five-digit code, rename and delete crews. Members add places to a crew and vote in a crew round. Each member can choose an icon for a crew, saved on their own device. |
| Explore | Search for people by name or username, open their profiles and save the places they saved. |
| Friends | Add or remove a person as a friend from their profile. Friends are listed on the user's own profile. |
| Theme | System, light or dark theme, restored when the app is reopened. |

## Data and Architecture

The code is organized in four layers. Services read and write the data and convert each record into a model object. Providers keep the data for the screens and notify them when it changes. Screens only use providers, so no screen calls Firebase or reads a file directly.

```
Data sources  →  Services  →  Providers  →  Screens
(Firebase Auth, Firestore, places.json, Shared Preferences)
```

### Models

All models are in `lib/models/`. `Place`, `Crew` and `PublicProfile` have `fromJson` and `toJson`. Missing and null fields get default values. Public profiles and their saved places also fall back to defaults for invalid field types, so one malformed profile can still be displayed with the others.

| Model | Fields |
| --- | --- |
| `Place` | id, name, area, address, imageUrl, coverAsset, rating, review, tags |
| `Crew` | id, name, ownerId, memberIds, inviteCode, sharedPlaces, additions, votes, earlierPlaces |
| `PublicProfile` | id, name, username, initials, avatarColor, savedSpots, visited, isUser |
| `Elimination` | places of the current round, liked places, round number and current card. Not saved. |

### Where the data is stored

| Data | Stored in | Who can see it |
| --- | --- | --- |
| User accounts | Firebase Authentication | Only the user |
| Crews | Firestore, `crews` | Members of the crew |
| Invitation codes | Firestore, `crewInvites` | A signed-in user who knows the code |
| Profiles | Firestore, `publicProfiles` | All signed-in users |
| Friend lists | Firestore, `userFriends` | Only the owner of the list |
| Places | `assets/data/places.json` | Everyone, it ships with the app |
| Saved places | Shared Preferences, under the user's ID, with a copy in the user's `publicProfiles` document | The list on the device: only that user. The copy: all signed-in users |
| Last search | Shared Preferences, under the user's ID | Only that user, on that device |
| Theme | Shared Preferences | Everyone who uses that device |

`publicProfiles` holds ten seeded demo profiles and one profile for each user who has signed in. A user's name, username and avatar are published when they open the app so other users can find them. Saving or removing a place applies that change to the public profile. Opening the app or reloading the local list does not replace the public saved places.

`userFriends/{userId}` holds a `friendIds` list. When a user adds another real user, both lists are updated, so the friendship shows on both profiles. Demo profiles have no account, so adding one changes only the user's own list.

### State management

| Provider | Holds |
| --- | --- |
| `AuthProvider` | The signed-in Firebase user |
| `ThemeProvider` | Theme mode |
| `PlaceSearchProvider` | Search results, loading and error state, last search |
| `SavedPicksProvider` | The user's saved places |
| `CrewProvider` | The user's crews, live from Firestore |
| `ExploreProvider` | Profiles for Explore, live from Firestore |
| `FriendsProvider` | The user's friend list, live from Firestore |

`AuthProvider` and `ThemeProvider` live for the whole app. The others are created again for each signed-in user, so one user never sees another user's picks, crews or friends. `setState` is used only for state inside a single widget, such as a form field or a card during a swipe. Screens that load data show a loading indicator, an empty message and an error message. Most error messages have a Retry button; Pick Your Spots goes back to Home instead. User actions are confirmed with a SnackBar.

### Search and elimination rounds

Every place has tags such as `moda`, `quiet` or `brunch`. The search finds these tags in the query and returns the places that have all of them, best rated first. Words that are not a tag are ignored. `PlaceSearchService` is the only class to replace when real place data, such as the Google Places API in our proposal, is added. `LastSearchPreferences` stores the last search for each user, and Home shows it as a **Last search** chip.

## Project Organization

| Path | Contents |
| --- | --- |
| `lib/main.dart` | Entry point, Firebase and provider setup, routes |
| `lib/models/` | Place, crew, profile and elimination round models |
| `lib/services/` | Authentication, place search, Firestore access for crews, Explore and friends, local storage for saved places, last search and theme |
| `lib/providers/` | Provider classes listed above |
| `lib/screens/` | Screens and user interactions |
| `lib/widgets/` | Shared navigation, headers, place cards, photos, crew rows and the code sheet |
| `lib/theme/` | Colors, text styles, spacing and light and dark themes |
| `assets/data/` | Demo venues used by the search |
| `assets/fonts/` | Plus Jakarta Sans font files |
| `assets/spots/` | Cover photos for the demo venues ([photo sources](assets/spot-photo-sources.md)) |
| `firestore.rules` | Firestore security rules |
| `tools/` | Script and data for seeding the demo profiles |

## Run the App

The app is developed with **Flutter 3.47.8** and **Dart 3.13.7**. The declared Dart SDK constraint is `^3.13.7`.

Install Flutter and set up an Android emulator, or Xcode and an iOS simulator on macOS. Check the setup first.

```sh
flutter --version
flutter doctor
```

Clone the repository, install the dependencies and run the app on an emulator or simulator.

```sh
git clone https://github.com/handeunaldi/cs310-term-project.git
cd cs310-term-project
flutter pub get
flutter devices
flutter run -d <device-id>
```

Use an Android or iOS device. The Firebase project has no web or macOS configuration, so Chrome and macOS are not supported. Internet access is needed for Firebase and for the network images.

### Firebase setup

The app uses the team's Firebase project `places-to-go-cs310` with **Email/Password** sign-in enabled. The Android and iOS client configuration is in the repository: `lib/firebase_options.dart`, `android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist`. These files contain client identifiers only, no private keys.

The Firestore database, the rules and the demo profiles are already set up in the team project. After changing `firestore.rules`, a team member with access deploys them again. The seed command only needs to be run once.

```sh
firebase deploy --only firestore:rules --project places-to-go-cs310
FIRESTORE_ACCESS_TOKEN="$(gcloud auth print-access-token)" node tools/seed_public_profiles.mjs places-to-go-cs310
```

The test account for the TAs is given in the submission PDF, not in this repository.

### Local Firebase emulators

The app can also run against the local Authentication and Firestore emulators. Start them and seed the demo profiles from a second terminal.

```sh
firebase emulators:start --only auth,firestore --project demo-places-to-go
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 node tools/seed_public_profiles.mjs demo-places-to-go
```

Android emulators reach the host at `10.0.2.2`, iOS simulators at `127.0.0.1`.

```sh
flutter run -d <android-device-id> --dart-define=FIREBASE_AUTH_EMULATOR_HOST=10.0.2.2
flutter run -d <ios-device-id> --dart-define=FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1
```

## Test Walkthrough

1. Sign up with a new account. Try the same email again and check the error message.
2. Tap **Brunch in Moda** on Home, like and skip places and tap **Done**. In Your Picks, tap **Add to profile**.
3. Open Profile, tap a saved place and remove it or share it with a crew.
4. In Crews, create a crew and note its code. Log in with a second account and join with the code. Share places with the crew, open the crew and vote with **Select your place**. Rename and delete the crew from the owner account.
5. In Explore, search for `@tunagenc`, open the profile, save one of the places and add the person as a friend. The friend appears on your Profile.
6. Find the second account in Explore and add it as a friend. Log in with the second account: the first account is listed under Friends too.
7. Change the theme in Profile, close and reopen the app. The theme, saved places and last search are still there and the user is still signed in.
8. Log out. The app returns to Login and the back button does not open signed-in screens.

Run `flutter analyze` before pushing.

## Team Responsibilities

### Step 1

| Member | Contribution |
| --- | --- |
| Yusuf Ali Matyar | App overview, intended users, core features and optional scope |
| Tuna Genç | API feasibility, data requirements, technical challenges and proposal review |
| Hande Ünaldı | Step 1 coordination and TA communication, GitHub access, README, Flutter `.gitignore` and initial commit |

### Step 2.2

| Member | Contribution |
| --- | --- |
| Hande Ünaldı | Flutter project setup, shared themes and custom font, Sign Up and Log In forms, initial Your Picks screen with model-based cards and removal |
| Yusuf Ali Matyar | Home, Pick Your Spots and the original Profile screen, sample crew data, bottom navigation and routes |
| Tuna Genç | Explore, sample profiles and saved spots, profile search, cover images, Crews, invitation codes, local storage and integration with Profile and Your Picks |

### Step 3

| Member | Contribution |
| --- | --- |
| Hande Ünaldı | Firebase project and Android and iOS setup, sign up, login and logout with error messages, keeping the user signed in and protecting signed-in screens, saved places per user, theme setting, team planning and testing of the merged app |
| Yusuf Ali Matyar | Place data, search service and provider, loading, empty and error states in Pick Your Spots, elimination rounds and swipe screen, last search, Home and Your Picks improvements, saving places from Explore profiles, merging the search and Firestore parts, README updates |
| Tuna Genç | Firestore setup and security rules, creating, joining, renaming and deleting crews, sharing picks with a crew, Explore profiles from Firestore and the seed script, crew voting |

## Technical References

- [Google Places API Data Reference](https://developers.google.com/maps/documentation/places/web-service/reference/rest/v1/places)
- [Google Places API Policies and Attributions](https://developers.google.com/maps/documentation/places/web-service/policies)
- [Demo photo sources](assets/spot-photo-sources.md)
