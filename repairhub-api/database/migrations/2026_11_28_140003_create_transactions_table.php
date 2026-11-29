<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('transactions', function (Blueprint $table) {
            $table->id();
            $table->string('transaction_code', 30)->unique();
            $table->foreignId('user_id')->constrained('users')->restrictOnDelete();
            $table->string('device_brand', 100);
            $table->string('device_model', 100);
            $table->text('problem_description');
            $table->string('device_photo', 255);
            $table->enum('status', [
                'pending',
                'accepted',
                'in_progress',
                'waiting_payment',
                'completed',
                'rejected',
                'cancelled',
            ])->default('pending');
            $table->decimal('estimated_total', 12, 2)->default(0);
            $table->decimal('final_cost', 12, 2)->nullable();
            $table->text('technician_notes')->nullable();
            $table->text('rejection_reason')->nullable();
            $table->dateTime('submitted_at');
            $table->dateTime('completed_at')->nullable();
            $table->timestamps();

            $table->index(['user_id', 'status']);
            $table->index('status');
            $table->index('submitted_at');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('transactions');
    }
};
