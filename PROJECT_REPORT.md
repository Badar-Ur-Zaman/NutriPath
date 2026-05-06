# NutriPath Project Report

## Title Page

**Project Title:** NutriPath - Personalized Nutrition Guidance Application  
**Course:** Mobile Application Development  
**Platform:** Flutter  
**Prepared By:** [Add student name]  
**Registration / Roll No:** [Add registration or roll number]  
**Submitted To:** [Add instructor name]  
**Department:** [Add department name]  
**Institution:** [Add institution name]  
**Date:** [Add submission date]

> Screenshot Placeholder: Add a polished app cover, logo, or landing screen screenshot here.

---

## Abstract

NutriPath is a Flutter-based mobile application designed to help users receive personalized nutrition guidance based on their physical profile, lifestyle, dietary preferences, health conditions, and fitness goals. The application collects user information through a guided onboarding flow, stores user profile data through Supabase authentication and database services, and generates weekly diet plans using an AI nutrition planning service.

The app also includes an AI Nutritionist chat feature where users can ask goal-aware nutrition questions, request meal swaps, get grocery ideas, and receive practical food guidance. NutriPath includes local caching for weekly plans, fallback meal planning when AI generation is unavailable, form validation, protected routes, loading states, error handling, and a consistent health-focused user interface.

---

## Introduction

Maintaining a healthy diet requires more than generic meal suggestions. A useful nutrition application should consider a user's age, gender, body measurements, activity level, allergies, medical considerations, diet type, and target goal. NutriPath addresses this need by combining structured profile collection with AI-assisted meal planning.

The app starts with a simple landing page, guides new users through profile setup, asks them to select a primary fitness goal, creates an account, and then presents a personalized dashboard. From the dashboard, the user can view a weekly diet plan and interact with an AI Nutritionist for additional support.

---

## Problem Statement

Many users struggle to follow nutrition plans because they are too generic, do not consider allergies or dietary restrictions, or are not aligned with personal goals such as fat loss, muscle gain, or weight maintenance. Manually creating a weekly meal plan is time-consuming, and users often need quick answers about substitutions, portions, groceries, and healthy habits.

NutriPath solves this problem by collecting relevant user details and using them to generate practical, personalized diet guidance in a mobile-friendly experience.

---

## Objectives

- To collect user health and lifestyle information through a guided onboarding process.
- To allow users to select a primary nutrition or fitness goal.
- To provide account creation and login through Supabase authentication.
- To store user profile information securely in a Supabase `profiles` table.
- To calculate estimated daily calories based on profile details.
- To generate a personalized seven-day diet plan with meals and calories.
- To provide fallback diet plans when the AI service is unavailable.
- To cache weekly plans locally to reduce repeated AI calls.
- To provide an AI Nutritionist chat feature for nutrition-related questions.
- To deliver a clean, responsive, and animated Flutter user interface.

---

## Scope

NutriPath focuses on personalized meal planning and nutrition support. The current implementation includes onboarding, authentication, profile storage, diet plan generation, dashboard display, AI chat, route protection, and automated tests.

The app does not currently include profile editing, meal logging, calorie tracking history, payment handling, push notifications, or administrative dashboards. These can be added as future improvements.

---

## Requirements

### Functional Requirements

| Requirement | Description |
| --- | --- |
| User onboarding | The app must collect user profile information in multiple guided steps. |
| Goal selection | The app must allow users to choose a main fitness or nutrition goal. |
| Account creation | The app must allow users to create accounts using email and password. |
| Login | The app must allow registered users to sign in securely. |
| Profile storage | The app must save user profile data in Supabase. |
| Dashboard | The app must display personalized profile, calorie, and diet plan details. |
| Weekly diet plan | The app must show a seven-day meal plan with breakfast, lunch, dinner, and snacks. |
| Plan regeneration | The app must allow users to refresh or regenerate a weekly diet plan. |
| AI chat | The app must allow users to ask nutrition-related questions. |
| Sign out | The app must allow users to safely end their session. |

### Non-Functional Requirements

| Requirement | Description |
| --- | --- |
| Usability | The app should provide clear screens, readable text, and guided navigation. |
| Reliability | The app should show fallback plans if AI generation fails. |
| Performance | The app should cache diet plans to avoid unnecessary repeated AI calls. |
| Security | The app should protect dashboard and chat routes behind authentication. |
| Maintainability | The app should keep UI, models, repositories, and services separated. |
| Testability | The app should support fake repositories and services in automated tests. |

---

## Technology Stack

| Layer | Technology |
| --- | --- |
| Frontend | Flutter, Dart, Material 3 |
| Authentication | Supabase Auth |
| Database | Supabase PostgreSQL |
| Backend logic | Supabase SQL functions and triggers |
| AI service | Groq OpenAI-compatible Chat Completions API |
| Local storage | SharedPreferences |
| Environment variables | flutter_dotenv |
| HTTP client | Dart `http` package |
| Testing | flutter_test |

---

## Project Structure

The main application code is organized under the `lib` directory.

```text
lib/
  main.dart
  routes/
    app_routes.dart
  models/
    auth_failure.dart
    chat_message.dart
    diet_plan.dart
    onboarding_data.dart
    signup_profile.dart
    user_profile.dart
  repositories/
    auth_repository.dart
    profile_repository.dart
    supabase_auth_repository.dart
    supabase_profile_repository.dart
  services/
    diet_service.dart
    input_validator.dart
    llm_service.dart
    supabase_service.dart
  presentation/
    screens/
      landing_screen.dart
      onboarding_screen.dart
      goal_selection_screen.dart
      signup_screen.dart
      login_screen.dart
      home_screen.dart
      chat_screen.dart
    widgets/
      animated_input_shell.dart
      auth_status_banner.dart
      auth_text_field.dart
      rotating_loading_icon.dart
      staggered_reveal.dart
  theme/
    app_colors.dart
    app_theme.dart
```

The Supabase migration is stored in:

```text
supabase/migrations/20260412000000_create_profiles_auth.sql
```

The automated tests are stored in:

```text
test/widget_test.dart
test/diet_services_test.dart
```

---

## System Overview

NutriPath follows a modular Flutter architecture. Screens handle user interaction, repositories abstract Supabase access, services manage diet plan and AI behavior, and models define structured data objects.

High-level flow:

1. The app starts from `main.dart`.
2. Supabase is initialized using values from `.env`.
3. `NutriPathApp` injects authentication, profile, diet plan, and LLM services.
4. `AppRoutes` manages navigation and protects authenticated routes.
5. New users complete onboarding and goal selection.
6. Signup sends profile metadata to Supabase Auth.
7. A Supabase trigger creates a row in the `profiles` table.
8. Logged-in users access the dashboard.
9. The dashboard loads the profile, calculates calories, and displays a weekly plan.
10. Users can regenerate the plan or open the AI Nutritionist chat.

---

## Application Entry Point

The application starts in `lib/main.dart`. It performs the following tasks:

- Ensures Flutter bindings are initialized.
- Sets the status bar style.
- Loads Supabase configuration from `.env`.
- Initializes Supabase.
- Creates and runs `NutriPathApp`.
- Injects Supabase authentication, profile repository, diet planning service, and LLM service.

This setup allows the app to be tested with fake repositories and services while using real Supabase and Groq services in production-like execution.

---

## Routing and Navigation

Routing is handled by `AppRoutes` in `lib/routes/app_routes.dart`.

Main routes:

| Route | Screen | Purpose |
| --- | --- | --- |
| `/` | LandingScreen | Entry screen with app introduction |
| `/onboarding` | OnboardingScreen | Collects user profile details |
| `/goal` | GoalSelectionScreen | Selects primary goal |
| `/signup` | SignupScreen | Creates account |
| `/login` | LoginScreen | Signs user in |
| `/home` | HomeScreen | Protected dashboard |
| `/chat` | ChatScreen | Protected AI Nutritionist chat |

Protected routes:

- Home and Chat require authentication.
- If a user is not authenticated, they are redirected to the login screen.
- Route transitions use fade and slide animations for a smoother user experience.

---

## Feature 1: Landing Screen

The landing screen introduces the NutriPath app and gives users two main actions:

- **Get Started:** Opens the onboarding flow for new users.
- **Sign In:** Opens the login screen for existing users.

The screen includes a health-themed icon, app name, short description, animated opacity transitions, and clear call-to-action buttons.

> Screenshot Placeholder: Add screenshot of the landing screen here.

---

## Feature 2: Multi-Step Onboarding

The onboarding screen is one of the main features of the application. It collects the information required to personalize diet plans.

The onboarding flow contains five steps:

1. **Basic Information**
   - Full name
   - Age
   - Gender selection

2. **Body Metrics**
   - Height input
   - Weight input
   - Height unit toggle between centimeters and feet/inches
   - Live height conversion badge
   - BMI preview with category

3. **Activity Level**
   - Sedentary
   - Light
   - Moderate
   - Active
   - Very Active

4. **Dietary Preferences**
   - No Restriction
   - Vegetarian
   - Vegan
   - Pescatarian
   - Halal
   - Keto
   - Food allergy selection

5. **Health Conditions**
   - None
   - Diabetes
   - Hypertension
   - Heart Disease
   - Thyroid Disorder
   - PCOS
   - Cholesterol
   - Anemia

The onboarding screen includes:

- A step counter.
- A progress bar.
- Back and continue navigation.
- Validation before moving to the next step.
- SnackBar messages for missing required fields.
- Animated input fields and selection cards.

At completion, the collected data is converted into an `OnboardingData` model and passed to the goal selection screen.

> Screenshot Placeholder: Add screenshot of onboarding step 1 here.

> Screenshot Placeholder: Add screenshot of body metrics and BMI preview here.

> Screenshot Placeholder: Add screenshot of dietary preferences or health conditions here.

---

## Feature 3: Goal Selection

After onboarding, users select their primary goal. This goal is used later for calorie adjustment and AI personalization.

Available goals:

- Weight Loss
- Muscle Gain
- Weight Maintenance
- Fat Loss
- General Fitness

Each goal is displayed as a selectable card with an icon, color, title, and description. If the user tries to continue without selecting a goal, the app displays a validation message.

After goal selection, the app moves to the signup screen and passes both the onboarding data and selected goal.

> Screenshot Placeholder: Add screenshot of goal selection screen here.

---

## Feature 4: Account Creation

The signup screen allows new users to create an account using:

- Email address
- Password

Validation rules:

- Email must not be empty.
- Email must follow a valid email format.
- Password must not be empty.
- Signup password must be at least 6 characters.

During signup:

1. The app validates the input fields.
2. It builds a `SignupProfile` object.
3. It sends the email, password, onboarding data, and goal to Supabase.
4. Supabase Auth creates the user.
5. A database trigger copies metadata into the `profiles` table.
6. If signup succeeds, the user is redirected to login with a success message.
7. If the email already exists, the user is redirected to login with an error message.

The screen also shows loading feedback with a rotating loading indicator.

> Screenshot Placeholder: Add screenshot of signup screen here.

---

## Feature 5: Login and Authentication

The login screen allows existing users to sign in with email and password.

Login behavior:

- Validates email and password fields.
- Checks whether the email exists using the Supabase `email_registered` RPC.
- Handles missing accounts with a friendly message.
- Handles invalid credentials.
- Handles unconfirmed email accounts.
- Redirects successful users to the protected home dashboard.

Authentication is abstracted behind `AuthRepository`, with `SupabaseAuthRepository` providing the real Supabase implementation. This improves testability and keeps UI code separate from authentication details.

> Screenshot Placeholder: Add screenshot of login screen here.

> Screenshot Placeholder: Add screenshot of login validation or error state here.

---

## Feature 6: Supabase Profile Storage

NutriPath uses Supabase for authentication and profile storage. The migration creates a `profiles` table with the following important fields:

- `id`
- `email`
- `name`
- `age`
- `gender`
- `height_cm`
- `weight_kg`
- `activity_level`
- `dietary_preference`
- `allergies`
- `health_conditions`
- `goal`
- `created_at`
- `updated_at`

The database migration also includes:

- Row Level Security on the `profiles` table.
- A policy allowing users to select their own profile.
- A policy allowing users to update their own profile.
- A function to update the `updated_at` timestamp automatically.
- An `email_registered` function for checking account existence.
- A `handle_new_user` trigger that creates or updates a profile when a Supabase Auth user is created.

This design keeps the user's authentication record and profile data connected through the same user ID.

> Screenshot Placeholder: Add screenshot of Supabase profiles table or SQL editor here.

---

## Feature 7: Personalized Dashboard

The home screen is the main dashboard after login. It loads the user's profile from Supabase and displays personalized information.

Dashboard components:

- Greeting using the user's first name.
- Sign out button.
- Goal chip.
- Estimated daily calorie chip.
- Activity summary card.
- Diet preference summary card.
- AI Nutritionist entry card.
- Weekly diet plan section.

The dashboard includes loading and error states:

- A loader is shown while profile data is being fetched.
- If profile loading fails, a dashboard error screen appears.
- The user can retry loading or sign out.

> Screenshot Placeholder: Add screenshot of dashboard top section here.

---

## Feature 8: Calorie Estimation

The app estimates daily calories inside the `UserProfile` model.

The calculation uses:

- Weight
- Height
- Age
- Gender adjustment
- Activity multiplier
- Goal adjustment

Activity multipliers:

| Activity Level | Multiplier |
| --- | --- |
| Sedentary | 1.2 |
| Light | 1.375 |
| Moderate | 1.55 |
| Active | 1.725 |
| Very Active | 1.9 |

Goal adjustments:

| Goal | Adjustment |
| --- | --- |
| Weight Loss | -450 kcal |
| Fat Loss | -450 kcal |
| Muscle Gain | +300 kcal |
| Weight Maintenance | 0 kcal |
| General Fitness | 0 kcal |

The final calorie estimate is clamped between 1200 and 4500 calories to keep generated targets within a practical range.

---

## Feature 9: Weekly Diet Plan

The weekly diet plan is displayed on the dashboard. It includes seven days, Monday through Sunday. Each day contains:

- Breakfast
- Lunch
- Dinner
- Snacks

Each meal includes:

- Meal name
- Approximate calories
- Short description

The plan UI supports:

- Expandable day cards.
- Current weekday expanded by default.
- Total calories planned per day.
- Meal icons and color-coded meal types.
- Regenerate button.
- Pull-to-refresh support.
- Loading message while the plan is being prepared.
- Status banner when showing cached or fallback plans.

> Screenshot Placeholder: Add screenshot of weekly diet plan collapsed cards here.

> Screenshot Placeholder: Add screenshot of expanded day meal details here.

---

## Feature 10: AI Diet Plan Generation

NutriPath uses `GroqLlmService` to generate AI diet plans. The service reads the following environment variables:

```text
GROQ_API_KEY
GROQ_MODEL
GROQ_BASE_URL
```

Default model:

```text
openai/gpt-oss-20b
```

Default base URL:

```text
https://api.groq.com/openai/v1
```

The AI receives a structured prompt containing:

- Age
- Gender
- Height
- Weight
- Activity level
- Dietary preference
- Allergies
- Health conditions
- Primary goal
- Estimated daily calories

The generated response must follow a strict weekly diet plan structure. For models that support it, the service requests a JSON schema response format. For other models, it requests a JSON object response format. The app then parses and validates the response using `WeeklyDietPlan.fromJson`.

Safety instructions in the prompt require the AI to:

- Avoid listed allergies.
- Respect dietary preferences.
- Respect health conditions.
- Avoid medical diagnosis or treatment instructions.
- Recommend qualified clinician guidance for serious health contexts.

---

## Feature 11: Local Diet Plan Cache

NutriPath caches generated weekly diet plans using SharedPreferences.

Cache behavior:

- Cache lasts for 7 days.
- Cache key includes user ID.
- Cache key includes a personalization hash.
- Cache key includes the selected AI model and response format.
- If the user's profile changes, the personalization hash changes and a new plan can be generated.
- Force refresh bypasses the cache.
- Invalid or expired cache entries are removed automatically.

This reduces unnecessary AI calls and improves app responsiveness.

---

## Feature 12: Fallback Diet Plan

If the AI service is not configured or the AI request fails, NutriPath generates a safe starter plan locally.

Fallback plan behavior:

- Creates a complete seven-day plan.
- Uses estimated daily calories.
- Splits calories approximately as:
  - Breakfast: 24 percent
  - Lunch: 32 percent
  - Dinner: 30 percent
  - Snacks: 14 percent
- Adjusts protein choices based on dietary preference.
- Adjusts breakfast and snack suggestions based on allergies.
- Adds notes such as foods to avoid.

This ensures that the dashboard remains useful even without an active AI key or network connection.

---

## Feature 13: AI Nutritionist Chat

The AI Nutritionist chat allows users to ask personalized nutrition questions.

Chat features:

- Personalized welcome message using the user's name and goal.
- User and assistant message bubbles.
- Typing indicator while waiting for a response.
- Auto-scroll to the newest message.
- Send button and keyboard submit support.
- Missing API key banner when chat is disabled.
- Friendly error message when the AI request fails.

The chat prompt includes the user's profile and instructs the assistant to answer nutrition, meal-planning, grocery, hydration, and habit questions. It also includes safety rules for allergies, health conditions, symptoms, pregnancy, eating disorders, diabetes medication, kidney disease, heart disease, and severe allergies.

For context control, the chat service sends only the most recent conversation history to the AI service.

> Screenshot Placeholder: Add screenshot of AI Nutritionist chat screen here.

> Screenshot Placeholder: Add screenshot of chat response or error state here.

---

## Feature 14: Input Validation and Error Handling

The app includes validation and user-friendly error handling across major flows.

Validation examples:

- Email format validation.
- Required password validation.
- Signup password length validation.
- Required onboarding field validation.
- Numeric parsing for age, height, and weight.
- Diet plan JSON structure validation.
- Supabase URL validation.

Error handling examples:

- Missing Supabase configuration.
- Invalid Supabase project URL.
- Email already registered.
- User not found.
- Invalid credentials.
- Email not confirmed.
- Supabase backend setup incomplete.
- Network errors.
- AI generation failure.
- Malformed AI response.

These checks make the app more reliable and easier to troubleshoot.

---

## Feature 15: User Interface and Theme

NutriPath uses a consistent Material 3 theme defined in `AppTheme` and `AppColors`.

Design characteristics:

- Health-focused green primary color.
- Warm orange accent color.
- Soft off-white background.
- Rounded cards and input fields.
- Clear text hierarchy.
- Reusable button and input styles.
- Animated transitions and reveal effects.

Reusable UI widgets:

- `AnimatedInputShell`
- `AuthTextField`
- `AuthStatusBanner`
- `RotatingLoadingIcon`
- `StaggeredReveal`

These widgets reduce repetition and keep the user interface consistent.

> Screenshot Placeholder: Add screenshot collage showing overall UI style here.

---

## Testing

The project includes widget tests and service tests.

Widget tests cover:

- App launches on the landing screen.
- Get Started opens onboarding.
- Completed onboarding opens goal selection.
- Sign In opens the login form.
- Login validates email format.
- Login handles missing account.
- Login handles invalid password.
- Login handles unconfirmed email.
- Login success opens home dashboard.
- Dashboard refreshes weekly plan.
- Chat sends a question and renders AI reply.
- Chat handles AI failure gracefully.
- Goal selection routes to signup.
- Signup validates password length.
- Duplicate signup redirects to login with error.
- Signup success redirects to login with message.
- Signup shows backend setup error.

Service tests cover:

- Supabase profile row parsing.
- Valid seven-day diet plan parsing.
- Rejection of malformed diet plan JSON.
- Diet plan cache behavior.
- Force refresh behavior.
- Fallback behavior when Groq is not configured.
- Fallback behavior when generation or parsing fails.

> Screenshot Placeholder: Add screenshot of test output here.

---

## Security Considerations

NutriPath includes several security-related design choices:

- Supabase Row Level Security is enabled on the `profiles` table.
- Users can only select or update their own profile.
- Email lookups are handled through a controlled Supabase RPC.
- Authentication state is checked before protected routes are opened.
- Supabase keys and Groq keys are read from environment variables.

Important note:

The `.env.example` file states that production deployments should proxy Groq requests through a backend or Supabase Edge Function. This is important because client-side mobile apps can expose bundled API keys. A production version should avoid shipping the Groq secret directly in the app.

---

## Limitations

- The app does not currently include profile editing after signup.
- Chat messages are not persisted after leaving the chat screen.
- Diet plan history is not stored in a remote database.
- The Groq API key is read by the app for demo or local use.
- There is no meal completion tracking.
- There is no grocery list generation screen.
- There is no admin panel.
- The app depends on Supabase configuration being completed correctly.
- AI recommendations are guidance only and are not a replacement for medical advice.

---

## Future Enhancements

- Add profile editing and recalculation of plans.
- Add meal tracking and daily progress charts.
- Add grocery list generation from weekly plans.
- Add saved favorite meals.
- Add notifications and reminders.
- Add water intake tracking.
- Add persistent chat history.
- Add server-side AI proxy using Supabase Edge Functions.
- Add nutrition macros such as protein, carbohydrates, and fats.
- Add export to PDF for weekly diet plans.
- Add support for regional cuisines and budget preferences.

---

## Conclusion

NutriPath is a complete Flutter nutrition guidance application that combines profile-based personalization, Supabase authentication, AI-powered weekly diet planning, fallback planning, local caching, and an AI Nutritionist chat. The app provides a smooth user journey from onboarding to dashboard use, while keeping its code organized into screens, models, repositories, services, widgets, routes, and theme files.

The project demonstrates important mobile application development concepts such as authentication, database integration, route protection, user input validation, local storage, API integration, UI animation, error handling, and automated testing. With future additions such as meal tracking, profile editing, and server-side AI proxying, NutriPath can be expanded into a more advanced nutrition management platform.

---

## Appendix A: Environment Configuration

The app expects a `.env` file based on `.env.example`.

Required Supabase values:

```text
SUPABASE_URL=https://your-project-ref.supabase.co
SUPABASE_ANON_KEY=your-public-anon-key
```

Optional AI values:

```text
GROQ_API_KEY=your-groq-api-key
GROQ_MODEL=openai/gpt-oss-20b
GROQ_BASE_URL=https://api.groq.com/openai/v1
```

---

## Appendix B: Main Data Models

| Model | Purpose |
| --- | --- |
| `OnboardingData` | Stores temporary profile data collected during onboarding |
| `SignupProfile` | Combines email, onboarding data, and goal for signup metadata |
| `UserProfile` | Represents the stored user profile loaded from Supabase |
| `WeeklyDietPlan` | Represents a seven-day meal plan |
| `DietDayPlan` | Represents meals for one day |
| `DietMeal` | Represents one meal with name, calories, and description |
| `ChatMessage` | Represents a user or assistant chat message |
| `AuthFailure` | Represents authentication failure categories and messages |

---

## Appendix C: Suggested Screenshots Checklist

- Landing screen
- Onboarding basic information
- Onboarding body metrics with BMI preview
- Onboarding activity level
- Onboarding dietary preferences
- Onboarding health conditions
- Goal selection
- Signup screen
- Login screen
- Login error state
- Dashboard header and summary cards
- Weekly diet plan list
- Expanded meal details
- AI Nutritionist chat
- Supabase profiles table
- Test output
