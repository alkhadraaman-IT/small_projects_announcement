<?php

namespace App\Http\Controllers;

use App\Models\Comment;
use Illuminate\Http\Request;

class CommentController extends Controller
{
    public function index($productId)
    {
        $comments = Comment::where('product_id', $productId)
            ->where('state', 1)
            ->orderBy('created_at', 'desc')
            ->get();

        return response()->json(['data' => $comments], 200);
    }

    public function store(Request $request)
    {
        $request->validate([
            'product_id' => 'required|integer|exists:products,id',
            'comment_text' => 'required|string|max:1000',
        ]);

        $comment = Comment::create([
            'user_id' => auth()->id(),
            'product_id' => $request->product_id,
            'comment_text' => $request->comment_text,
            'state' => 1,
        ]);

        return response()->json(['data' => $comment], 201);
    }
}