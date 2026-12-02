<?php
// XTEC ************ FITXER AFEGIT - Fitxer pel monitoratge
// 2011.05.06 @fbassas

require_once __DIR__ . '/wp-config.php';

$msg = '';
// Check database connection
$isok = username_exists('admin');
if (!$isok) {
    $msg .= 'ERROR: No es pot connectar a la base de dades<br/><br/>';
}

// Check connection to data files. The output of the commands goes to the PHP log, because the page is public
$wpcontentdir = __DIR__ . '/wp-content';
$blogsdir = $wpcontentdir . '/blogs.dir';

if (!is_writable($blogsdir)) {
    $msg .= 'ERROR: No es pot accedir al sistema de fitxers';
    error_log('works.php: No es pot accedir al sistema de fitxers. Reviseu el punt de muntatge ' . $blogsdir);
    log_command('ls -la ' . escapeshellarg($wpcontentdir));
    log_command('ls -la ' . escapeshellarg($blogsdir));
    log_command('df -h ' . escapeshellarg($wpcontentdir));
}

if (empty($msg)) {
    $msg = 'OK';
}

echo $msg;


function log_command(string $command): void
{
    $output = [];
    exec($command . ' 2>&1', $output);
    error_log('works.php: $ ' . $command . "\n" . implode("\n", $output));
}
