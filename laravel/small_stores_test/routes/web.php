<?php

use Illuminate\Support\Facades\Route;
use Illuminate\Support\Facades\Response;

Route::get('/image/{filename}', function ($filename) {
    $path = storage_path('app/public/' . $filename);

    if (!file_exists($path)) {
        abort(404);
    }

    return Response::file($path, [
        'Access-Control-Allow-Origin' => '*',  // هذا يسمح للـ Flutter Web بالوصول
    ]);
});


Route::get('/storage/{path}', function ($path) {
    $root = realpath(storage_path('app/public'));
    abort_if($root === false, 404);

    $file = realpath($root . DIRECTORY_SEPARATOR . $path);
    abort_unless(
        $file !== false && str_starts_with($file, $root . DIRECTORY_SEPARATOR) && is_file($file),
        404
    );

    return response()->file($file, [
        'Access-Control-Allow-Origin' => '*',
        'Access-Control-Allow-Methods' => 'GET, OPTIONS',
        'Access-Control-Allow-Headers' => 'Origin, Content-Type, Accept, Authorization',
    ]);
})->where('path', '.*');


Route::get('/', function () {
    return view('welcome');
});
