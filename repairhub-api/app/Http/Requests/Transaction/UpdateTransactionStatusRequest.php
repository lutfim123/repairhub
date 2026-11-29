<?php

namespace App\Http\Requests\Transaction;

use App\Models\Transaction;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateTransactionStatusRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'status' => [
                'required',
                'string',
                Rule::in([
                    Transaction::STATUS_ACCEPTED,
                    Transaction::STATUS_REJECTED,
                    Transaction::STATUS_IN_PROGRESS,
                    Transaction::STATUS_WAITING_PAYMENT,
                    Transaction::STATUS_COMPLETED,
                    Transaction::STATUS_CANCELLED,
                ]),
            ],
            'final_cost' => ['nullable', 'numeric', 'min:0'],
            'technician_notes' => ['nullable', 'string', 'max:2000'],
            'rejection_reason' => ['nullable', 'string', 'max:1000'],
        ];
    }
}
