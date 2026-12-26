# The rule reads the crash's cars and people

**What there is:** once the crash is drawn from its models (pull request #2797), the rule's reading of a vehicle (`PlacementPictures.vehicle_of()`) does not take the crash's box from the picture's own two cars (`CarCrash`), and its four people, two drivers and two who look on, are neither judged nor named as left out. No suite flags either (the review of #2850).

**Built when:** the crash's box is read off its two cars, and each of its four people is judged by the rule or named beside it with the reason it is not.
