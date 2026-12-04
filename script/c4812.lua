-- WXDi-P06-001 一覇一絡 (ピース)
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- あなたのレベル３のルリグ１体を対象とし、ターン終了時まで、それは以下の能力を得る。
-- 『【自】《ターン１回》：このルリグがアタックしたとき、対戦相手のライフクロス１枚をクラッシュする。対戦相手がそのカードのライフバーストを使用することを選んだ場合、《無》《無》を支払ってもよい。そうした場合、そのカードのライフバーストは発動しない。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.DreamColors(tp)>=3 end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.SelectTarget(tp,function(x) return x:GetLevel()==3 end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,1,1,nil):GetFirst()
    if not tc then return end
    -- [まで] ターン終了時まで. 근사: 상대가 라이프 버스트를 고르기 전에, 맨 위가 라이프 버스트를 가졌으면 《無》《無》를 낼지 먼저 묻는다(FAQ 2)
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_ATTACK)
    g:SetCountLimit(1)
    g:SetReset(RESET_PHASE+PHASE_END)
    g:SetOperation(function(e2,tp2)
      local top=Duel.GetLifetopGroup(1-tp2,1):GetFirst()
      local stop=top and top:IsLifeBurst() and Duel.CanPayEna(tp2,"{C}{C}") and Duel.SelectYesNo(tp2) and Duel.PayEna(tp2,"{C}{C}")
      Duel.Crush(1-tp2,1,false,stop)
    end)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
end
-- 「【ドリームチーム】合計３種類以上の色を持つ」: 내 루리그 3체가 가진 색의 종류 수
function s.DreamColors(tp)
  local bits=0
  for x in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do bits=bits|x:GetColor() end
  local n=0
  for _,col in ipairs{COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK} do if bits&col~=0 then n=n+1 end end
  return n
end
