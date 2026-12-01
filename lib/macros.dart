/// Expands CopilotKit's FlightCard and WeatherReport macros into the
/// standard components a2ui_kit draws, as the playground's server does.
///
/// A separate library from `package:a2ui_kit/a2ui_kit.dart`: rendering never
/// expands macros (the render catalog does not list them, and a stray macro
/// on the wire fails like any unknown component), so an app imports this
/// only where it runs the expansion itself.
///
/// ```dart
/// import 'package:a2ui_kit/macros.dart';
///
/// final expanded = a2uiKitMacros.expandSync(components); // FlightCard
/// final live = await a2uiKitMacros.expand(components); // WeatherReport too
/// ```
///
/// `a2uiKitMacros.expand` loads a WeatherReport's forecast with
/// `fetchWeather`, which sends the place to OpenStreetMap's Nominatim and to
/// Open-Meteo from the device. Read their terms before shipping it (Nominatim's
/// usage policy, Open-Meteo's free tier is for non-commercial use), or expand
/// with your own forecast through `expandWeatherReport`.
library;

export 'src/macros/macro.dart'
    show
        ExpandedMacros,
        MacroDefinition,
        MacroExpander,
        MacroExpansion,
        MacroNode,
        derive,
        flatten,
        given,
        h,
        isDynamic;
export 'src/macros/macros.dart'
    show
        a2uiKitMacros,
        expandFlightCard,
        expandMacroSample,
        expandWeatherReport,
        flightCardMacro,
        flightCardSampleCall,
        weatherReportMacro,
        weatherReportSampleCall;
export 'src/macros/weather.dart'
    show
        Weather,
        WeatherCurrent,
        WeatherDay,
        WeatherHour,
        WeatherPlace,
        sampleLisbonWeather;
export 'src/macros/weather_fetch.dart'
    show A2uiJsonGet, describeWmo, fetchWeather;

// PORT STATUS: confidence=high todos=0 upstream=none
