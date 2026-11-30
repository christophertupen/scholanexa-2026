<?php

namespace App\Policies;

use App\Models\User;

class EmailOtpPolicy extends BasePolicy
{
    protected array $roles = ['admin'];

    public function create(User $user): bool
    {
        return false;
    }

    public function update(User $user): bool
    {
        return false;
    }

    public function delete(User $user): bool
    {
        return false;
    }

    public function deleteAny(User $user): bool
    {
        return false;
    }
}
