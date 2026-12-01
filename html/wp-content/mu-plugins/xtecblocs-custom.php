<?php

/**
 * Plugin Name:       XTECBlocs Custom
 * Description:       Customizations of XTECBlocs: the menu of the administration always expanded and the classic editor
 *                    of widgets.
 * Version:           1.0
 * Requires at least: 5.8
 * Requires PHP:      7.4
 * Author:            Toni Ginard
 * License:           GPL v2
 * License URI:       https://www.gnu.org/licenses/old-licenses/gpl-2.0.html
 */

/**
 * Copyright 2026 Departament d'Educació i Formació Professional
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License, version 2, as
 * published by the Free Software Foundation.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin St, Fifth Floor, Boston, MA  02110-1301  USA
 */

defined('ABSPATH') || exit;

add_action('admin_head', 'xtecblocs_expand_admin_menu');
add_action('enqueue_block_editor_assets', 'xtecblocs_exit_fullscreen_editor');

// WordPress uses the block editor of widgets since version 5.8, unless this filter says otherwise
add_filter('use_widgets_block_editor', '__return_false');

/**
 * Expands the menu of the administration. WordPress folds it when the user has collapsed it (setting 'mfold') and,
 * unless the setting 'unfold' is set, when the window is between 783 and 960 pixels wide. Both settings are changed
 * only for the current request, right before WordPress uses them to set the classes of the body, so the preferences
 * of the user aren't saved.
 */
function xtecblocs_expand_admin_menu(): void
{
    global $_updated_user_settings;

    $settings = get_all_user_settings();
    $settings['mfold'] = 'o';
    $settings['unfold'] = '1';
    $_updated_user_settings = $settings;
}

/**
 * Turns off the fullscreen mode of the block editor of the posts, which hides the menu of the administration. The mode
 * is a preference of the user, so it is turned off once the editor is loaded only if it is on.
 */
function xtecblocs_exit_fullscreen_editor(): void
{
    $script = <<<'JS'
wp.domReady(function () {
    window._wpLoadBlockEditor.then(function () {
        if (wp.data.select('core/preferences').get('core/edit-post', 'fullscreenMode')) {
            wp.data.dispatch('core/preferences').set('core/edit-post', 'fullscreenMode', false);
        }
    });
});
JS;

    // The script of the post editor is only loaded in the post editor, not in the site editor
    wp_add_inline_script('wp-edit-post', $script);
}
