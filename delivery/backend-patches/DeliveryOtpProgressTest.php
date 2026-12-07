<?php
namespace Tests\Feature;

use App\Order;
use App\Http\Controllers\Api\DboyController;
use Illuminate\Http\Request;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class DeliveryOtpProgressTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();
        config(['database.default' => 'sqlite', 'database.connections.sqlite.database' => ':memory:', 'cache.default' => 'array']);
        DB::purge('sqlite');
        Schema::create('delivery_boys', function (Blueprint $t) { $t->increments('id'); });
        Schema::create('orders', function (Blueprint $t) { $t->increments('id'); $t->integer('dboy'); $t->integer('status'); });
        DB::table('delivery_boys')->insert(['id'=>20]);
    }
    public function test_pickup_cannot_reopen_a_cancelled_or_completed_order()
    {
        foreach ([2,5] as $status) {
            DB::table('orders')->updateOrInsert(['id'=>100], ['dboy'=>20, 'status'=>$status]);
            $response = (new DboyController)->verifyPickupOtp(new Request(['order_id'=>100, 'dboy_id'=>20, 'otp'=>'1234']));
            $this->assertSame(422, $response->getStatusCode());
            $this->assertSame($status, (int) DB::table('orders')->where('id',100)->value('status'));
        }
    }
    public function test_notification_failure_does_not_fail_the_saved_otp_progress()
    {
        \Illuminate\Support\Facades\Log::shouldReceive('warning')->once()->with('Delivery progress notification failed', ['order_id'=>100]);
        $order = \Mockery::mock(Order::class)->makePartial();
        $order->id = 100;
        $order->shouldReceive('notify')->once()->with(100)->andThrow(new \RuntimeException('Simulated transport failure'));
        $method = new \ReflectionMethod(DboyController::class, 'notifyDeliveryProgress');
        $method->setAccessible(true);
        $method->invoke(new DboyController, $order);
        $this->assertSame(100, $order->id);
    }
}
