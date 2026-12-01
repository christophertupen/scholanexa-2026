<?php

namespace App\Policies;

use App\Models\User;

abstract class BasePolicy
{
    /** @var array<int, string> */
    protected array $roles = ['admin', 'akademik'];

    public function viewAny(User $user): bool
    {
        return $this->allows($user);
    }

    public function view(User $user): bool
    {
        return $this->allows($user);
    }

    public function create(User $user): bool
    {
        return $this->allows($user);
    }

    public function update(User $user): bool
    {
        return $this->allows($user);
    }

    public function delete(User $user): bool
    {
        return $this->allows($user);
    }

    public function deleteAny(User $user): bool
    {
        return $this->allows($user);
    }

    public function restore(User $user): bool
    {
        return $this->allows($user);
    }

    public function restoreAny(User $user): bool
    {
        return $this->allows($user);
    }

    public function forceDelete(User $user): bool
    {
        return $this->allows($user);
    }

    public function forceDeleteAny(User $user): bool
    {
        return $this->allows($user);
    }

    public function replicate(User $user): bool
    {
        return $this->allows($user);
    }

    public function reorder(User $user): bool
    {
        return $this->allows($user);
    }

    protected function allows(User $user): bool
    {
        return $user->hasAnyRole($this->roles);
    }
}
