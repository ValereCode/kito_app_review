# 0001 — Kotlin intégré dès le départ

## Contexte

AGP 9 intègre Kotlin, et Flutter prévoit de retirer le support du plugin Gradle Kotlin appliqué à la main. `in_app_review` ne supporte pas le Kotlin intégré.

## Décision

Le plugin utilise le Kotlin intégré : il n'applique ni `kotlin-android` ni `org.jetbrains.kotlin.android`. La configuration Gradle est en Kotlin DSL, et `com.google.android.play:review-ktx` est en dernière version stable. Aucun code Java.

## Conséquences

- L'app d'exemple compile avec `android.builtInKotlin=true`, ce qui demande Flutter 3.47+ et AGP 9+.
- Les versions de Play Core et de Gradle sont à tenir à jour dans ce dépôt.
- Ni Java ni Gradle en Groovy ne sont acceptés.
