<?php

namespace App\Policies;

class UserPolicy extends BasePolicy
{
    protected array $roles = ['admin'];
}
