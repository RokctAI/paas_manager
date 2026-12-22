// Copyright (c) 2026 ROKCT INTELLIGENCE (PTY) LTD
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as published
// by the Free Software Foundation, version 3.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.

// Bundled English (en) UI strings for this SDK's manifest.json tr_keys
// (backend keys). Backend-served rows always win; this is the offline/
// unseeded fallback consulted by base_sdk's BundledTranslations registry.
const Map<String, String> kProductivityEnTranslations = {
  // The company goals board (queue item 167).
  'productivity_this_quarter': "This quarter",
  'productivity_this_week': "This week",
  'productivity_goal_on_track': "On track",
  'productivity_goal_behind': "Behind",
  'productivity_goal_off_track': "Off track",
  'productivity_goal_aim': "aim",

  // Hardcoded UI copy moved to trkeys (Ray, 2026-11-20).
  'productivity_task_reminder': 'Task Reminder',
  'productivity_write_it_down': 'Write it down…',
  'productivity_calendar_mode': 'Calendar mode',
  'productivity_tasks': 'Tasks',
  'productivity_search_tasks_or_categories': 'Search tasks or categories...',
  'productivity_personal_mastery': 'Personal mastery',
  'productivity_plan_on_a_page': 'Plan on a page',
  'productivity_all_pillars': 'All pillars',
  'productivity_long_term': 'Long term',
  'productivity_in_an_hour': 'In an hour',
  'productivity_tomorrow_morning': 'Tomorrow morning',
  'productivity_next_week': 'Next week',
  'productivity_pick_a_time': 'Pick a time',
  'productivity_delete_note': 'Delete note',

  // Filled by scripts/trkeys-gaps (every key the SDK uses now has copy).
  'describe_the_plant_before_it_can_be_serviced': 'Describe the plant before it can be serviced',
  'from_template': 'From template',
  'megachar_maintenance': 'Megachar maintenance',
  'new_note': 'New note',
  'new_task': 'New task',
  'phfix_vessel_maintenance': 'pH-fix vessel maintenance',
  'plant_setup': 'Plant setup',
  'pre_filter_replacement': 'Pre-filter replacement',
  'ro_filter_replacement': 'RO filter replacement',
  'ro_membrane_replacement': 'RO membrane replacement',
  'softener_maintenance': 'Softener maintenance',
};
