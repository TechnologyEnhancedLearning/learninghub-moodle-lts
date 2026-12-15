<?php  // Moodle configuration file

unset($CFG);
global $CFG;
$CFG = new stdClass();

$CFG->dbtype    = 'sqlsrv';   // 'mysqli';
$CFG->dblibrary = 'native';
$CFG->dbhost    = 'DB-HOST-NAME';
$CFG->dbname    = 'DB-NAME';
$CFG->dbuser    = 'DB-USER-NAME';
$CFG->dbpass    = 'DB-USER-PASSWORD';
$CFG->prefix    = 'mdl_';
$CFG->dboptions = array (
  'dbpersist' => false,
  'dbport' => 1433,   // 'dbport' => 3306,
  'dbsocket' => '',
  'dbcollation' => 'SQL_Latin1_General_CP1_CI_AS'  // 'dbcollation' => 'utf8mb4_unicode_ci'
);

$CFG->wwwroot   = 'WWW-ROOT';
$CFG->dataroot  = 'DATA-ROOT';
$CFG->admin     = 'admin';

$CFG->directorypermissions = 0777;
$logouturl = $CFG->logouturl = 'index.php';

$CFG->tool_generator_users_password = 'TOOL-GENERATOR-PASSWORD';

$CFG->sslproxy = true;

$CFG->phpunit_prefix = 'phpu_';
$CFG->phpunit_dataroot = 'phpu_moodledata';

$CFG->recordrtc_audio = false;
$CFG->recordrtc_video = false;

$CFG->disableupdateautodeploy = true;
$CFG->preventfilepermissions = true;

//$CFG->theme = 'boost';
// Disable DB sessions to let Redis handle them
$CFG->dbsessions = false;

// Configure Redis Session Driver
$CFG->session_handler_class = '\core\session\redis';
$CFG->session_redis_host = 'moodle-cache-pgvle.redis.cache.windows.net';
$CFG->session_redis_port = 6379; // Or 6380 for SSL

// Tell Moodle to use TLS encryption explicitly
//$CFG->session_redis_encrypt = ['verify_peer' => true]; 

$CFG->session_redis_auth = 'REDIS_PRIMARY_ACCESS_KEY'; // Leave blank if unauthenticated in dev
$CFG->session_redis_database = 0; // Default database index
$CFG->session_redis_prefix = 'moodle_sess_'; // Unique prefix for your cluster
$CFG->session_redis_serializer_use_igbinary = true; // Requires php-igbinary
$CFG->session_redis_compressor = 'gzip'; // Or 'gzip' / 'none'

$CFG->localcachedir = '/tmp/moodlelocalcache';
$CFG->localrequestdir = '/tmp/moodle-localrequest';

//@error_reporting(E_ALL | E_STRICT);
//@ini_set('display_errors', '1');
//$CFG->debug = E_ALL;
//$CFG->debugdisplay = true;

//$CFG->xsendfile = 'X-Sendfile';
//$CFG->altcacheconfigpath = '/var/www/html/muc-config.php';

require_once(__DIR__ . '/lib/setup.php');

// There is no php closing tag in this file,
// it is intentional because it prevents trailing whitespace problems!
