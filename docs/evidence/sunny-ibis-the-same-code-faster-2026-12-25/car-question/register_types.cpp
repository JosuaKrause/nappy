#include "register_types.h"
#include "way_past_her.h"
#include "core/object/class_db.h"

void initialize_nappy_crowd_module(ModuleInitializationLevel p_level) {
	if (p_level == MODULE_INITIALIZATION_LEVEL_SCENE) {
		GDREGISTER_CLASS(NativeWayPastHer);
	}
}
void uninitialize_nappy_crowd_module(ModuleInitializationLevel p_level) {}
