<?php
namespace Tests\Feature;

use App\Order;
use App\Http\Controllers\Api\DboyController;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class AssignmentControllerForTest extends DboyController
{
    public $notifications = [];
    protected function assignmentResponse(Order $order, $dboyId)
    {
        return response()->json(['order' => ['id' => $order->id, 'st' => $order->status, 'dboy' => $order->dboy]]);
    }
    protected function notifyAssignment(Order $order) { $this->notifications[] = $order->id; }
    protected function dashboardSummary($dboyId, $orderType = null) { return []; }
}

class DeliveryAcceptanceTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();
        config(['database.default' => 'sqlite', 'database.connections.sqlite.database' => ':memory:', 'cache.default' => 'array']);
        DB::purge('sqlite');
        Schema::create('orders', function (Blueprint $t) {
            $t->increments('id'); $t->integer('status'); $t->integer('dboy')->nullable();
            $t->integer('decline')->nullable(); $t->integer('store_id')->default(0); $t->integer('city_id')->default(0);
            $t->integer('odate')->default(1); $t->integer('payment_method')->default(2);
            $t->decimal('subtotal_productos')->default(10); $t->decimal('costo_delivery')->default(1); $t->decimal('d_charges')->default(1);
            $t->timestamps();
        });
        Schema::create('delivery_boys', function (Blueprint $t) {
            $t->increments('id'); $t->integer('city_id')->default(0); $t->integer('store_id')->default(0);
            $t->decimal('credito_buena_fe')->default(500); $t->integer('credito_buena_fe_usable')->default(1);
            $t->decimal('lat', 12, 7)->nullable(); $t->decimal('lng', 12, 7)->nullable(); $t->timestamps();
        });
        DB::table('delivery_boys')->insert(['id' => 20, 'credito_buena_fe' => 500, 'credito_buena_fe_usable' => 1]);
        $this->app->instance('request', Request::create('/api/dboy/accept', 'GET', ['order_id' => 100, 'dboy_id' => 20]));
    }
    private function order($owner, $status) { DB::table('orders')->insert(['id' => 100, 'dboy' => $owner, 'status' => $status, 'payment_method' => 2]); }

    public function test_assigned_available_order_moves_to_pickup_and_retry_is_idempotent()
    {
        $this->order(20, 1);
        $controller = new AssignmentControllerForTest;
        $this->assertSame(3, $controller->accept()->getData(true)['order']['st']);
        $this->assertSame(3, $controller->accept()->getData(true)['order']['st']);
        $this->assertSame([100], $controller->notifications);
        $this->assertEquals(20, DB::table('orders')->value('dboy'));
    }
    public function test_new_available_order_is_assigned_to_requesting_rider()
    {
        $this->order(0, 1);
        $controller = new AssignmentControllerForTest;
        $data = $controller->accept()->getData(true)['order'];
        $this->assertSame(3, $data['st']);
        $this->assertSame(20, $data['dboy']);
        $this->assertSame([100], $controller->notifications);
    }
    public function test_an_active_order_is_not_downgraded_or_notified_twice()
    {
        $this->order(20, 4);
        $controller = new AssignmentControllerForTest;
        $this->assertSame(4, $controller->accept()->getData(true)['order']['st']);
        $this->assertSame([], $controller->notifications);
    }
    public function test_an_order_owned_by_someone_else_is_not_changed()
    {
        $this->order(21, 1);
        $controller = new AssignmentControllerForTest;
        $this->assertSame(403, $controller->accept()->getStatusCode());
        $this->assertEquals(21, DB::table('orders')->value('dboy'));
        $this->assertEquals(1, DB::table('orders')->value('status'));
        $this->assertSame([], $controller->notifications);
    }
    public function test_blocked_credit_cannot_recover_an_available_assignment()
    {
        $this->order(20, 1);
        DB::table('delivery_boys')->where('id', 20)->update(['credito_buena_fe' => 0]);
        $controller = new AssignmentControllerForTest;
        $this->assertSame(422, $controller->accept()->getStatusCode());
        $this->assertEquals(1, DB::table('orders')->value('status'));
        $this->assertSame([], $controller->notifications);
    }
    public function test_pending_cash_assignment_keeps_the_cash_credit_limit()
    {
        $this->order(20, 1);
        DB::table('orders')->where('id', 100)->update(['payment_method' => 1, 'subtotal_productos' => 1000]);
        $controller = new AssignmentControllerForTest;
        $this->assertSame(422, $controller->accept()->getStatusCode());
        $this->assertEquals(1, DB::table('orders')->value('status'));
        $this->assertEquals(20, DB::table('orders')->value('dboy'));
        $this->assertSame([], $controller->notifications);
    }

}
