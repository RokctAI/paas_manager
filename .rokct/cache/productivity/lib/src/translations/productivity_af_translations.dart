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

// Bundled Afrikaans (af) UI strings for this SDK's manifest.json tr_keys
// (backend keys). Backend-served rows always win; this is the offline/
// unseeded fallback consulted by base_sdk's BundledTranslations registry.
const Map<String, String> kProductivityAfTranslations = {
  // The company goals board (queue item 167).
  'productivity_this_quarter': "Hierdie kwartaal",
  'productivity_this_week': "Hierdie week",
  'productivity_goal_on_track': "Op koers",
  'productivity_goal_behind': "Agter",
  'productivity_goal_off_track': "Van koers af",
  'productivity_goal_aim': "doel",

  // Hardcoded UI copy moved to trkeys (Ray, 2026-11-20).
  'productivity_task_reminder': 'Taakherinnering',
  'productivity_write_it_down': 'Skryf dit neer…',
  'productivity_calendar_mode': 'Kalendermodus',
  'productivity_tasks': 'Take',
  'productivity_search_tasks_or_categories': 'Soek take of kategorieë...',
  'productivity_personal_mastery': 'Persoonlike bemeestering',
  'productivity_plan_on_a_page': 'Plan op een bladsy',
  'productivity_all_pillars': 'Alle pilare',
  'productivity_long_term': 'Langtermyn',
  'productivity_in_an_hour': 'Oor \'n uur',
  'productivity_tomorrow_morning': 'Môreoggend',
  'productivity_next_week': 'Volgende week',
  'productivity_pick_a_time': 'Kies \'n tyd',
  'productivity_delete_note': 'Skrap nota',

  // Filled by scripts/trkeys-gaps (every key the SDK uses now has copy).
  'describe_the_plant_before_it_can_be_serviced': 'Beskryf die aanleg voordat dit gediens kan word',
  'from_template': 'Uit sjabloon',
  'megachar_maintenance': 'Megachar-onderhoud',
  'new_note': 'Nuwe nota',
  'new_task': 'Nuwe taak',
  'phfix_vessel_maintenance': 'pH-fix-houer onderhoud',
  'plant_setup': 'Aanlegopstelling',
  'pre_filter_replacement': 'Voorfilter vervang',
  'ro_filter_replacement': 'RO-filter vervang',
  'ro_membrane_replacement': 'RO-membraan vervang',
  'softener_maintenance': 'Versagter-onderhoud',
};
