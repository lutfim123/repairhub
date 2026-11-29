<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Profile\UpdatePasswordRequest;
use App\Http\Requests\Profile\UpdateProfileRequest;
use App\Support\MediaStorage;
use App\Traits\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ProfileController extends Controller
{
    use ApiResponse;

    /**
     * Get the authenticated user's profile.
     */
    public function show(Request $request): JsonResponse
    {
        return $this->successResponse($request->user(), 'Data profil berhasil diambil.');
    }

    /**
     * Update the authenticated user's profile and optional avatar image.
     */
    public function update(UpdateProfileRequest $request): JsonResponse
    {
        $user = $request->user();
        $validated = $request->validated();

        unset($validated['avatar']);

        if ($request->hasFile('avatar')) {
            $validated['avatar'] = MediaStorage::replace(
                $request->file('avatar'),
                $user->avatar,
                'avatars'
            );
        }

        $user->fill($validated);
        $user->save();

        return $this->successResponse($user->fresh(), 'Profil berhasil diperbarui.');
    }

    /**
     * Change the authenticated user's password.
     */
    public function updatePassword(UpdatePasswordRequest $request): JsonResponse
    {
        $user = $request->user();
        $user->password = $request->validated('password');
        $user->save();

        return $this->successResponse(null, 'Password berhasil diperbarui.');
    }
}
