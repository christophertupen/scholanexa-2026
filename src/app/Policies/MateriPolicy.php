<?php

namespace App\Policies;

class MateriPolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik', 'guru'];
}
