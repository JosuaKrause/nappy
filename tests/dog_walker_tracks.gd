class_name DogWalkerTracks
extends RefCounted
## **Two real walks of day 1's lesson (3), read off the walk rig once and committed as the mock**: where she stands and
## where the camera's view is centred every tenth of a second, from the second lesson (3)'s dog walker is created
## to a second after she has landed on the far sidewalk of his street, and where he is created and which way he walks.
## Her camera leads her as the windowed game's does and trails her turns (`tests/tutorial_walk_rig.gd`'s
## `FollowCamera`), so a view told from these is the one the game tells and not one centred on her.
## Made with `tests/probes/walk_thoughts_by_seed.gd` on day 1, `WALK_MODES=HIS`, two seeds: 2, his street running up
## the screen from the corner, read by a player who stands two seconds where his thought finds her
## (`WALK_STAND=1 WALK_REACT=2.0`); and 1, his street running down the screen, read by a player who follows the
## drawn line for one and a half seconds (`WALK_REACT=1.5`). The mock holds only what the dog walker's stop is
## judged against, never the rig that made it.

## Seconds between two places of a track.
const STEP := 0.1

## Seed 2, his street running up the screen from the corner: he is created at `UP_HIS_START` and walks down
## (south, y growing) his street toward the corner she crosses; she stands two seconds where his thought finds her
## and then walks to the corner and over his street.
const UP_HIS_START := Vector2(1952.0, 2515.2)
const UP_HIS_WAY := Vector2.DOWN
static func up_her() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(2189.6, 2720), Vector2(2180.4, 2720), Vector2(2171.2, 2720),
		Vector2(2162, 2720), Vector2(2152.8, 2720), Vector2(2144, 2720),
		Vector2(2134.8, 2720), Vector2(2125.6, 2720), Vector2(2116.4, 2720),
		Vector2(2107.2, 2720), Vector2(2098, 2720), Vector2(2088.8, 2720),
		Vector2(2088.8, 2720), Vector2(2088.8, 2720), Vector2(2088.8, 2720),
		Vector2(2088.8, 2720), Vector2(2088.8, 2720), Vector2(2088.8, 2720),
		Vector2(2088.8, 2720), Vector2(2088.8, 2720), Vector2(2088.8, 2720),
		Vector2(2088.8, 2720), Vector2(2088.8, 2720), Vector2(2088.8, 2720),
		Vector2(2088.8, 2720), Vector2(2088.8, 2720), Vector2(2088.8, 2720),
		Vector2(2088.8, 2720), Vector2(2088.8, 2720), Vector2(2088.8, 2720),
		Vector2(2088.8, 2720), Vector2(2088.8, 2720), Vector2(2088.8, 2720),
		Vector2(2080, 2720), Vector2(2070.8, 2720), Vector2(2061.6, 2720),
		Vector2(2052.4, 2720), Vector2(2043.2, 2720), Vector2(2034, 2720),
		Vector2(2024.8, 2720), Vector2(2016, 2720), Vector2(2006.8, 2720),
		Vector2(1997.6, 2720), Vector2(1988.4, 2720), Vector2(1979.2, 2720),
		Vector2(1970, 2720), Vector2(1960.8, 2720), Vector2(1952, 2720),
		Vector2(1942.8, 2720), Vector2(1933.6, 2720), Vector2(1924.4, 2720),
		Vector2(1915.2, 2720), Vector2(1906, 2720), Vector2(1896.8, 2720),
		Vector2(1887.6, 2720), Vector2(1878.4, 2720), Vector2(1869.2, 2720),
		Vector2(1860, 2720), Vector2(1850.8, 2720), Vector2(1841.6, 2720),
		Vector2(1832.4, 2720), Vector2(1824, 2720), Vector2(1824, 2710.8),
		Vector2(1824, 2701.6), Vector2(1824, 2692.4), Vector2(1824, 2683.2),
		Vector2(1824, 2674), Vector2(1824, 2664.8), Vector2(1824, 2655.6),
		Vector2(1824, 2646.4),
	])
static func up_camera() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(2161.5, 2720), Vector2(2152.4, 2720), Vector2(2143.2, 2720),
		Vector2(2134, 2720), Vector2(2124.8, 2720), Vector2(2115.7, 2720),
		Vector2(2106.6, 2720), Vector2(2097.5, 2720), Vector2(2088.4, 2720),
		Vector2(2079.2, 2720), Vector2(2070, 2720), Vector2(2060.8, 2720),
		Vector2(2060.8, 2720), Vector2(2060.8, 2720), Vector2(2060.8, 2720),
		Vector2(2060.8, 2720), Vector2(2060.8, 2720), Vector2(2060.8, 2720),
		Vector2(2060.8, 2720), Vector2(2060.8, 2720), Vector2(2060.8, 2720),
		Vector2(2060.8, 2720), Vector2(2060.8, 2720), Vector2(2060.8, 2720),
		Vector2(2060.8, 2720), Vector2(2060.8, 2720), Vector2(2060.8, 2720),
		Vector2(2060.8, 2720), Vector2(2060.8, 2720), Vector2(2060.8, 2720),
		Vector2(2060.8, 2720), Vector2(2060.8, 2720), Vector2(2060.8, 2720),
		Vector2(2051.7, 2720), Vector2(2042.6, 2720), Vector2(2033.5, 2720),
		Vector2(2024.4, 2720), Vector2(2015.2, 2720), Vector2(2006, 2720),
		Vector2(1996.8, 2720), Vector2(1987.7, 2720), Vector2(1978.6, 2720),
		Vector2(1969.5, 2720), Vector2(1960.4, 2720), Vector2(1951.2, 2720),
		Vector2(1942, 2720), Vector2(1932.8, 2720), Vector2(1923.7, 2720),
		Vector2(1914.6, 2720), Vector2(1905.5, 2720), Vector2(1896.4, 2720),
		Vector2(1887.2, 2720), Vector2(1878, 2720), Vector2(1868.8, 2720),
		Vector2(1859.6, 2720), Vector2(1850.4, 2720), Vector2(1841.2, 2720),
		Vector2(1832, 2720), Vector2(1822.8, 2720), Vector2(1813.6, 2720),
		Vector2(1804.4, 2720), Vector2(1795.3, 2720), Vector2(1799.6, 2710.5),
		Vector2(1804.2, 2699.6), Vector2(1808.6, 2688.2), Vector2(1812.2, 2676.8),
		Vector2(1815.2, 2665.8), Vector2(1817.4, 2655.1), Vector2(1819.1, 2644.8),
		Vector2(1820.4, 2634.7),
	])

## Seed 1, his street running down the screen from the corner: he is created at `DOWN_HIS_START` and walks up
## (north, y shrinking) toward the corner; she follows the line one and a half seconds, which turns her onto his
## sidewalk toward him, then turns back and crosses to the far sidewalk.
const DOWN_HIS_START := Vector2(3168.0, 3116.8)
const DOWN_HIS_WAY := Vector2.UP
static func down_her() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(2930.4, 2848), Vector2(2939.6, 2848), Vector2(2948.8, 2848),
		Vector2(2958, 2848), Vector2(2967.2, 2848), Vector2(2976, 2848),
		Vector2(2985.2, 2848), Vector2(2994.4, 2848), Vector2(3003.6, 2848),
		Vector2(3012.8, 2848), Vector2(3022, 2848), Vector2(3031.2, 2848),
		Vector2(3040, 2848), Vector2(3049.2, 2848), Vector2(3058.4, 2848),
		Vector2(3067.6, 2848), Vector2(3076.8, 2848), Vector2(3086, 2848),
		Vector2(3095.2, 2848), Vector2(3104, 2848), Vector2(3113.2, 2848),
		Vector2(3122.4, 2848), Vector2(3131.6, 2848), Vector2(3140.8, 2848),
		Vector2(3150, 2848), Vector2(3159.2, 2848), Vector2(3168, 2848),
		Vector2(3168, 2857.2), Vector2(3168, 2866.4), Vector2(3168, 2875.6),
		Vector2(3168, 2884.8), Vector2(3168, 2894), Vector2(3168, 2903.2),
		Vector2(3168, 2912), Vector2(3168, 2921.2), Vector2(3168, 2930.4),
		Vector2(3168, 2921.2), Vector2(3168, 2912), Vector2(3168, 2902.8),
		Vector2(3168, 2893.6), Vector2(3168, 2884.4), Vector2(3168, 2875.2),
		Vector2(3168, 2866), Vector2(3168, 2864), Vector2(3177.2, 2864),
		Vector2(3186.4, 2864), Vector2(3195.6, 2864), Vector2(3204.8, 2864),
		Vector2(3214, 2864), Vector2(3223.2, 2864), Vector2(3232.4, 2864),
		Vector2(3241.6, 2864), Vector2(3250.8, 2864), Vector2(3260, 2864),
		Vector2(3269.2, 2864), Vector2(3278.4, 2864), Vector2(3287.6, 2864),
		Vector2(3296, 2864), Vector2(3296, 2873.2), Vector2(3296, 2882.4),
		Vector2(3296, 2891.6), Vector2(3296, 2900.8), Vector2(3296, 2910),
		Vector2(3296, 2919.2), Vector2(3296, 2928.4), Vector2(3296, 2937.6),
		Vector2(3296, 2946.8), Vector2(3296, 2956), Vector2(3296, 2965.2),
		Vector2(3296, 2974.4), Vector2(3296, 2983.6), Vector2(3296, 2992.8),
		Vector2(3296, 3002), Vector2(3296, 3011.2),
	])
static func down_camera() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(2958.5, 2848), Vector2(2967.6, 2848), Vector2(2976.8, 2848),
		Vector2(2986, 2848), Vector2(2995.2, 2848), Vector2(3004.3, 2848),
		Vector2(3013.4, 2848), Vector2(3022.5, 2848), Vector2(3031.6, 2848),
		Vector2(3040.8, 2848), Vector2(3050, 2848), Vector2(3059.2, 2848),
		Vector2(3068.3, 2848), Vector2(3077.4, 2848), Vector2(3086.5, 2848),
		Vector2(3095.6, 2848), Vector2(3104.8, 2848), Vector2(3114, 2848),
		Vector2(3123.2, 2848), Vector2(3132.3, 2848), Vector2(3141.4, 2848),
		Vector2(3150.5, 2848), Vector2(3159.6, 2848), Vector2(3168.8, 2848),
		Vector2(3178, 2848), Vector2(3187.2, 2848), Vector2(3196.3, 2848),
		Vector2(3192.2, 2857.5), Vector2(3187.6, 2868.4), Vector2(3183.4, 2879.8),
		Vector2(3179.7, 2891.2), Vector2(3176.8, 2902.2), Vector2(3174.6, 2912.9),
		Vector2(3172.9, 2923.2), Vector2(3171.6, 2933.1), Vector2(3170.6, 2942.8),
		Vector2(3169.9, 2933.5), Vector2(3169.4, 2921.3), Vector2(3169, 2907.9),
		Vector2(3168.8, 2894.5), Vector2(3168.5, 2881.8), Vector2(3168.4, 2869.7),
		Vector2(3168.3, 2858.3), Vector2(3168.2, 2848), Vector2(3181.4, 2850),
		Vector2(3194.9, 2852.5), Vector2(3208.3, 2855), Vector2(3221.1, 2857.1),
		Vector2(3233.2, 2858.8), Vector2(3244.6, 2860.1), Vector2(3255.5, 2861.1),
		Vector2(3266, 2861.9), Vector2(3276.2, 2862.4), Vector2(3286.1, 2862.9),
		Vector2(3295.8, 2863.2), Vector2(3305.3, 2863.4), Vector2(3314.8, 2863.6),
		Vector2(3324.2, 2863.7), Vector2(3320, 2873.2), Vector2(3315.5, 2884.2),
		Vector2(3311.2, 2895.7), Vector2(3307.6, 2907.1), Vector2(3304.7, 2918.1),
		Vector2(3302.5, 2928.8), Vector2(3300.8, 2939.2), Vector2(3299.5, 2949.3),
		Vector2(3298.6, 2959.1), Vector2(3297.9, 2968.8), Vector2(3297.4, 2978.4),
		Vector2(3297, 2987.8), Vector2(3296.7, 2997.2), Vector2(3296.5, 3006.6),
		Vector2(3296.4, 3015.9), Vector2(3296.3, 3025.2),
	])
