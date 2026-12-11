<?php  // Moodle configuration file

unset($CFG);
global $CFG;
$CFG = new stdClass();

$CFG->dbtype    = 'mysqli';   // mysqli sqlsrv pgsql
$CFG->dblibrary = 'native';
$CFG->dbhost    = 'DB-HOST-NAME';
$CFG->dbname    = 'DB-NAME';
$CFG->dbuser    = 'DB-USER-NAME';
$CFG->dbpass    = 'DB-USER-PASSWORD';
$CFG->prefix    = 'mdl_';
$CFG->dboptions = array (
  'dbpersist' => false,
  'dbport' => 3306,    //  3306 1433 5432
  'dbsocket' => false,
  'dbcollation' => 'utf8mb4_unicode_ci'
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

$CFG->bigbluebuttonbn_server_url = 'BBB-SERVER-URL';
$CFG->bigbluebuttonbn_shared_secret = 'BBB-SHARED-SECRET';

// Disable DB sessions to let Redis handle them
$CFG->dbsessions = false;

//Allow read only sessions
$CFG->enable_read_only_sessions = true;

// Configure Redis Session Driver
$CFG->session_handler_class = '\core\session\redis';
$CFG->session_redis_host = 'moodle-cache.redis.cache.windows.net';
$CFG->session_redis_port = 6379; // Or 6380 for SSL
$CFG->session_redis_auth = 'REDIS_PRIMARY_ACCESS_KEY'; // Leave blank if unauthenticated in dev
$CFG->session_redis_database = 1; // Default database index
$CFG->session_redis_prefix = 'moodle_sess_'; // Unique prefix for your cluster
$CFG->session_redis_acquire_lock_timeout = 120;
$CFG->session_redis_acquire_lock_warn = 10;
$CFG->session_redis_serializer_use_igbinary = true;  //Shrink session payload sizes

// The following config required the Open LMS Redis Lock plugin
//$CFG->lock_factory = '\local_redislock\lock\redis_lock_factory';
//$CFG->local_redislock_redis_server = 'moodle-cache.redis.cache.windows.net:6379';
//$CFG->local_redislock_redis_auth = 'REDIS_PRIMARY_ACCESS_KEY';
//$CFG->local_redislock_logging = false; // Prevents excessive CLI log output

$CFG->localcachedir = '/tmp/moodle-localcache';
$CFG->localrequestdir = '/tmp/moodle-localrequest';

$CFG->lock_factory = '\core\lock\db_record_lock_factory';

require_once(__DIR__ . '/lib/setup.php');

// There is no php closing tag in this file,
// it is intentional because it prevents trailing whitespace problems!
