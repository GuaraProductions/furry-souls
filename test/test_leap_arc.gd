extends GutBaseTest


func test_arc_peaks_at_height_and_lands_at_flight_time() -> void:
	var height: float = 3.0
	var flight: float = 0.8
	var v0: float = LeapArc.launch_speed(height, flight)
	var g: float = LeapArc.gravity(height, flight)
	# Apex: v0 / g seconds after takeoff, at v0^2 / (2 g) meters.
	assert_almost_eq(v0 / g, flight * 0.5, 0.0001)
	assert_almost_eq(v0 * v0 / (2.0 * g), height, 0.0001)
	# Back on the ground at the flight time.
	assert_almost_eq(v0 * flight - 0.5 * g * flight * flight, 0.0, 0.0001)


func test_no_flight_time_gives_no_arc() -> void:
	assert_eq(LeapArc.launch_speed(3.0, 0.0), 0.0)
	assert_eq(LeapArc.gravity(3.0, 0.0), 0.0)
