<?php
namespace Tests\Feature;

use App\Delivery;
use App\Support\ApiSessions;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Env;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class DeliveryProfileUploadTest extends TestCase
{
    private $root;
    protected function setUp(): void
    {
        parent::setUp();
        config(['database.default' => 'sqlite', 'database.connections.sqlite.database' => ':memory:', 'cache.default' => 'array']);
        DB::purge('sqlite');
        Schema::create('delivery_boys', function (Blueprint $t) {
            $t->increments('id'); $t->string('name')->nullable(); $t->string('email')->nullable();
            $t->string('password'); $t->integer('status')->default(0); $t->string('profile_img')->nullable(); $t->timestamps();
        });
        DB::table('delivery_boys')->insert(['id' => 20, 'name' => 'Prueba foto', 'password' => 'hash-only-test', 'status' => 0]);
        $this->root = sys_get_temp_dir().'/dtodo-photo-'.bin2hex(random_bytes(5));
        mkdir($this->root, 0700, true);
        Env::getRepository()->set('PUBLIC_UPLOAD_ROOT', $this->root);
        $this->app->instance('path.public', $this->root);
    }
    protected function tearDown(): void
    {
        Env::getRepository()->clear('PUBLIC_UPLOAD_ROOT');
        if ($this->root) {
            $iterator = new \RecursiveIteratorIterator(new \RecursiveDirectoryIterator($this->root, \FilesystemIterator::SKIP_DOTS), \RecursiveIteratorIterator::CHILD_FIRST);
            foreach ($iterator as $file) $file->isDir() ? rmdir($file->getPathname()) : unlink($file->getPathname());
            rmdir($this->root);
        }
        parent::tearDown();
    }
    public function test_flutter_multipart_saves_a_real_photo_and_returns_a_renderable_url()
    {
        $path = $this->root.'/input.png';
        file_put_contents($path, base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jF1cAAAAASUVORK5CYII='));
        $file = new UploadedFile($path, 'perfil.png', 'application/octet-stream', UPLOAD_ERR_OK, true);
        $token = ApiSessions::issue(Delivery::find(20), 'delivery')['access_token'];
        $response = $this->withToken($token)->post('/api/dboy/updateProfilePhoto', ['user_id' => 20, 'id' => 20, 'profile_img' => $file], ['Accept' => 'application/json']);
        $response->assertOk()->assertJson(['success' => true, 'data' => true]);
        $data = $response->json();
        $this->assertNotEmpty($data['file_name']);
        $this->assertStringContainsString('/upload/delivery/', $data['image_url']);
        $this->assertEquals($data['file_name'], DB::table('delivery_boys')->where('id',20)->value('profile_img'));
        $this->assertFileExists($this->root.'/upload/delivery/'.$data['file_name']);
    }
}
